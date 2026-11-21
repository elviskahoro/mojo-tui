"""GENERATED FILE — do not edit by hand.

Goldens for the W1.3 tests (task W1.3, 00 §4.4-§4.5), converted
from the ultraviolet golden JSON checked in under
tests/goldens/ultraviolet/ (decode/, keytable/, scan/; see
tests/goldens/README.md for provenance). Regenerate with
`python3 tools/goldens/gen_w13_data.py`.

Event tags mirror tui.term.decoder: 1 KeyPress, 2 KeyRelease,
3 Unknown, 4 Multi (KeyPress+CPR), 5 CursorPosition,
6 ModifyOtherKeys, 7 PasteStart, 8 PasteEnd, 9 Paste, 10 Focus,
11 Blur. Tag -1 marks an event whose decoding belongs to a
later wave (mouse/reply content, win32): only its consumed byte
count is asserted. `compare_scan` is False when a scan result
contains such an event.
"""

from std.collections import List


# --- data shapes (plain values; the test file constructs decoders) ---


struct W13Ev(Copyable, Movable):
    var tag: Int
    var code: Int
    var mod: Int
    var text: String
    var shifted: Int
    var base: Int
    var repeat_: Bool
    var str_: String
    var ks_: String
    var unk_kind: Int
    var unk_bytes: List[UInt8]
    var x: Int
    var y: Int
    var value: Int

    def __init__(out self):
        self.tag = 0
        self.code = 0
        self.mod = 0
        self.text = ""
        self.shifted = 0
        self.base = 0
        self.repeat_ = False
        self.str_ = ""
        self.ks_ = ""
        self.unk_kind = 0
        self.unk_bytes = List[UInt8]()
        self.x = 0
        self.y = 0
        self.value = 0


def _ev(tag: Int) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    return e^


def _ev_key(
    tag: Int,
    code: Int,
    mod: Int,
    text: String,
    shifted: Int,
    base: Int,
    rep: Bool,
    str_: String,
    ks_: String,
) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    e.code = code
    e.mod = mod
    e.text = text
    e.shifted = shifted
    e.base = base
    e.repeat_ = rep
    e.str_ = str_
    e.ks_ = ks_
    return e^


def _ev_unk(kind: Int, hex_: String) -> W13Ev:
    var e = W13Ev()
    e.tag = 3
    e.unk_kind = kind
    e.unk_bytes = _hbytes(hex_)
    return e^


def _ev_multi(
    code: Int,
    mod: Int,
    text: String,
    shifted: Int,
    base: Int,
    x: Int,
    y: Int,
    str_: String,
    ks_: String,
) -> W13Ev:
    var e = W13Ev()
    e.tag = 4
    e.code = code
    e.mod = mod
    e.text = text
    e.shifted = shifted
    e.base = base
    e.x = x
    e.y = y
    e.str_ = str_
    e.ks_ = ks_
    return e^


def _ev_pos(x: Int, y: Int) -> W13Ev:
    var e = W13Ev()
    e.tag = 5
    e.x = x
    e.y = y
    return e^


def _ev_val(tag: Int, value: Int) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    e.value = value
    return e^


def _ev_text(tag: Int, text: String) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    e.text = text
    return e^


def _hval(ch: Int) -> Int:
    if ch >= 0x30 and ch <= 0x39:
        return ch - 0x30
    if ch >= 0x61 and ch <= 0x66:
        return ch - 0x57
    if ch >= 0x41 and ch <= 0x46:
        return ch - 0x37
    return 0


def _hbytes(hex_: String) -> List[UInt8]:
    var bs = List[UInt8]()
    for b in hex_.bytes():
        bs.append(b)
    var out = List[UInt8]()
    var i = 0
    var n = len(bs)
    while i + 1 < n:
        var hi = _hval(Int(bs[i]))
        var lo = _hval(Int(bs[i + 1]))
        out.append(UInt8(hi * 16 + lo))
        i += 2
    return out^


def _evlist(*evs: W13Ev) -> List[W13Ev]:
    var out = List[W13Ev]()
    for e in evs:
        out.append(e.copy())
    return out^


struct W13Step(Copyable, Movable):
    var n: Int
    var ev: W13Ev

    def __init__(out self, n: Int, ev: W13Ev):
        self.n = n
        self.ev = ev.copy()


def _step(n: Int, ev: W13Ev) -> W13Step:
    return W13Step(n, ev)


def _steps(*steps: W13Step) -> List[W13Step]:
    var out = List[W13Step]()
    for s in steps:
        out.append(s.copy())
    return out^


struct W13Scan(Copyable, Movable):
    var n: Int
    var events: List[W13Ev]

    def __init__(out self, n: Int, events: List[W13Ev]):
        self.n = n
        self.events = events.copy()


def _scan(n: Int, events: List[W13Ev]) -> W13Scan:
    return W13Scan(n, events.copy())


struct W13Case(Copyable, Movable):
    var legacy: Int
    var input: List[UInt8]
    var steps: List[W13Step]
    var scan: W13Scan
    var scan_expired: W13Scan
    var has_expired: Bool
    var compare_scan: Bool

    def __init__(
        out self,
        legacy: Int,
        input: String,
        steps: List[W13Step],
        scan: W13Scan,
        scan_expired: W13Scan,
        has_expired: Bool,
        compare_scan: Bool,
    ):
        self.legacy = legacy
        self.input = _hbytes(input)
        self.steps = steps.copy()
        self.scan = scan.copy()
        self.scan_expired = scan_expired.copy()
        self.has_expired = has_expired
        self.compare_scan = compare_scan


def _case(
    legacy: Int,
    input: String,
    steps: List[W13Step],
    scan: W13Scan,
    scan_expired: W13Scan,
    has_expired: Bool,
    compare_scan: Bool,
) -> W13Case:
    return W13Case(legacy, input, steps, scan, scan_expired, has_expired, compare_scan)


def w13_ascii_cases() raises -> List[W13Case]:
    """decode/ascii_bytes.json: every single byte 0x00-0x7F."""
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "01",
            _steps(_step(1, _ev_key(1, 97, 4, "", 0, 0, False, "ctrl+a", "ctrl+a"))),
            _scan(1, _evlist(_ev_key(1, 97, 4, "", 0, 0, False, "ctrl+a", "ctrl+a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "02",
            _steps(_step(1, _ev_key(1, 98, 4, "", 0, 0, False, "ctrl+b", "ctrl+b"))),
            _scan(1, _evlist(_ev_key(1, 98, 4, "", 0, 0, False, "ctrl+b", "ctrl+b"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "03",
            _steps(_step(1, _ev_key(1, 99, 4, "", 0, 0, False, "ctrl+c", "ctrl+c"))),
            _scan(1, _evlist(_ev_key(1, 99, 4, "", 0, 0, False, "ctrl+c", "ctrl+c"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "04",
            _steps(_step(1, _ev_key(1, 100, 4, "", 0, 0, False, "ctrl+d", "ctrl+d"))),
            _scan(1, _evlist(_ev_key(1, 100, 4, "", 0, 0, False, "ctrl+d", "ctrl+d"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "05",
            _steps(_step(1, _ev_key(1, 101, 4, "", 0, 0, False, "ctrl+e", "ctrl+e"))),
            _scan(1, _evlist(_ev_key(1, 101, 4, "", 0, 0, False, "ctrl+e", "ctrl+e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "06",
            _steps(_step(1, _ev_key(1, 102, 4, "", 0, 0, False, "ctrl+f", "ctrl+f"))),
            _scan(1, _evlist(_ev_key(1, 102, 4, "", 0, 0, False, "ctrl+f", "ctrl+f"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "07",
            _steps(_step(1, _ev_key(1, 103, 4, "", 0, 0, False, "ctrl+g", "ctrl+g"))),
            _scan(1, _evlist(_ev_key(1, 103, 4, "", 0, 0, False, "ctrl+g", "ctrl+g"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0a",
            _steps(_step(1, _ev_key(1, 106, 4, "", 0, 0, False, "ctrl+j", "ctrl+j"))),
            _scan(1, _evlist(_ev_key(1, 106, 4, "", 0, 0, False, "ctrl+j", "ctrl+j"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0b",
            _steps(_step(1, _ev_key(1, 107, 4, "", 0, 0, False, "ctrl+k", "ctrl+k"))),
            _scan(1, _evlist(_ev_key(1, 107, 4, "", 0, 0, False, "ctrl+k", "ctrl+k"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0c",
            _steps(_step(1, _ev_key(1, 108, 4, "", 0, 0, False, "ctrl+l", "ctrl+l"))),
            _scan(1, _evlist(_ev_key(1, 108, 4, "", 0, 0, False, "ctrl+l", "ctrl+l"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0e",
            _steps(_step(1, _ev_key(1, 110, 4, "", 0, 0, False, "ctrl+n", "ctrl+n"))),
            _scan(1, _evlist(_ev_key(1, 110, 4, "", 0, 0, False, "ctrl+n", "ctrl+n"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0f",
            _steps(_step(1, _ev_key(1, 111, 4, "", 0, 0, False, "ctrl+o", "ctrl+o"))),
            _scan(1, _evlist(_ev_key(1, 111, 4, "", 0, 0, False, "ctrl+o", "ctrl+o"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "10",
            _steps(_step(1, _ev_key(1, 112, 4, "", 0, 0, False, "ctrl+p", "ctrl+p"))),
            _scan(1, _evlist(_ev_key(1, 112, 4, "", 0, 0, False, "ctrl+p", "ctrl+p"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "11",
            _steps(_step(1, _ev_key(1, 113, 4, "", 0, 0, False, "ctrl+q", "ctrl+q"))),
            _scan(1, _evlist(_ev_key(1, 113, 4, "", 0, 0, False, "ctrl+q", "ctrl+q"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "12",
            _steps(_step(1, _ev_key(1, 114, 4, "", 0, 0, False, "ctrl+r", "ctrl+r"))),
            _scan(1, _evlist(_ev_key(1, 114, 4, "", 0, 0, False, "ctrl+r", "ctrl+r"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "13",
            _steps(_step(1, _ev_key(1, 115, 4, "", 0, 0, False, "ctrl+s", "ctrl+s"))),
            _scan(1, _evlist(_ev_key(1, 115, 4, "", 0, 0, False, "ctrl+s", "ctrl+s"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "14",
            _steps(_step(1, _ev_key(1, 116, 4, "", 0, 0, False, "ctrl+t", "ctrl+t"))),
            _scan(1, _evlist(_ev_key(1, 116, 4, "", 0, 0, False, "ctrl+t", "ctrl+t"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "15",
            _steps(_step(1, _ev_key(1, 117, 4, "", 0, 0, False, "ctrl+u", "ctrl+u"))),
            _scan(1, _evlist(_ev_key(1, 117, 4, "", 0, 0, False, "ctrl+u", "ctrl+u"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "16",
            _steps(_step(1, _ev_key(1, 118, 4, "", 0, 0, False, "ctrl+v", "ctrl+v"))),
            _scan(1, _evlist(_ev_key(1, 118, 4, "", 0, 0, False, "ctrl+v", "ctrl+v"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "17",
            _steps(_step(1, _ev_key(1, 119, 4, "", 0, 0, False, "ctrl+w", "ctrl+w"))),
            _scan(1, _evlist(_ev_key(1, 119, 4, "", 0, 0, False, "ctrl+w", "ctrl+w"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "18",
            _steps(_step(1, _ev_key(1, 120, 4, "", 0, 0, False, "ctrl+x", "ctrl+x"))),
            _scan(1, _evlist(_ev_key(1, 120, 4, "", 0, 0, False, "ctrl+x", "ctrl+x"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "19",
            _steps(_step(1, _ev_key(1, 121, 4, "", 0, 0, False, "ctrl+y", "ctrl+y"))),
            _scan(1, _evlist(_ev_key(1, 121, 4, "", 0, 0, False, "ctrl+y", "ctrl+y"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1a",
            _steps(_step(1, _ev_key(1, 122, 4, "", 0, 0, False, "ctrl+z", "ctrl+z"))),
            _scan(1, _evlist(_ev_key(1, 122, 4, "", 0, 0, False, "ctrl+z", "ctrl+z"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1c",
            _steps(_step(1, _ev_key(1, 92, 4, "", 0, 0, False, "ctrl+\\", "ctrl+\\"))),
            _scan(1, _evlist(_ev_key(1, 92, 4, "", 0, 0, False, "ctrl+\\", "ctrl+\\"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1d",
            _steps(_step(1, _ev_key(1, 93, 4, "", 0, 0, False, "ctrl+]", "ctrl+]"))),
            _scan(1, _evlist(_ev_key(1, 93, 4, "", 0, 0, False, "ctrl+]", "ctrl+]"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1e",
            _steps(_step(1, _ev_key(1, 94, 4, "", 0, 0, False, "ctrl+^", "ctrl+^"))),
            _scan(1, _evlist(_ev_key(1, 94, 4, "", 0, 0, False, "ctrl+^", "ctrl+^"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1f",
            _steps(_step(1, _ev_key(1, 95, 4, "", 0, 0, False, "ctrl+_", "ctrl+_"))),
            _scan(1, _evlist(_ev_key(1, 95, 4, "", 0, 0, False, "ctrl+_", "ctrl+_"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "20",
            _steps(_step(1, _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"))),
            _scan(1, _evlist(_ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "21",
            _steps(_step(1, _ev_key(1, 33, 0, "!", 0, 0, False, "!", "!"))),
            _scan(1, _evlist(_ev_key(1, 33, 0, "!", 0, 0, False, "!", "!"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "22",
            _steps(_step(1, _ev_key(1, 34, 0, '"', 0, 0, False, '"', '"'))),
            _scan(1, _evlist(_ev_key(1, 34, 0, '"', 0, 0, False, '"', '"'))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "23",
            _steps(_step(1, _ev_key(1, 35, 0, "#", 0, 0, False, "#", "#"))),
            _scan(1, _evlist(_ev_key(1, 35, 0, "#", 0, 0, False, "#", "#"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "24",
            _steps(_step(1, _ev_key(1, 36, 0, "$", 0, 0, False, "$", "$"))),
            _scan(1, _evlist(_ev_key(1, 36, 0, "$", 0, 0, False, "$", "$"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "25",
            _steps(_step(1, _ev_key(1, 37, 0, "%", 0, 0, False, "%", "%"))),
            _scan(1, _evlist(_ev_key(1, 37, 0, "%", 0, 0, False, "%", "%"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "26",
            _steps(_step(1, _ev_key(1, 38, 0, "&", 0, 0, False, "&", "&"))),
            _scan(1, _evlist(_ev_key(1, 38, 0, "&", 0, 0, False, "&", "&"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "27",
            _steps(_step(1, _ev_key(1, 39, 0, "'", 0, 0, False, "'", "'"))),
            _scan(1, _evlist(_ev_key(1, 39, 0, "'", 0, 0, False, "'", "'"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "28",
            _steps(_step(1, _ev_key(1, 40, 0, "(", 0, 0, False, "(", "("))),
            _scan(1, _evlist(_ev_key(1, 40, 0, "(", 0, 0, False, "(", "("))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "29",
            _steps(_step(1, _ev_key(1, 41, 0, ")", 0, 0, False, ")", ")"))),
            _scan(1, _evlist(_ev_key(1, 41, 0, ")", 0, 0, False, ")", ")"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "2a",
            _steps(_step(1, _ev_key(1, 42, 0, "*", 0, 0, False, "*", "*"))),
            _scan(1, _evlist(_ev_key(1, 42, 0, "*", 0, 0, False, "*", "*"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "2b",
            _steps(_step(1, _ev_key(1, 43, 0, "+", 0, 0, False, "+", "+"))),
            _scan(1, _evlist(_ev_key(1, 43, 0, "+", 0, 0, False, "+", "+"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "2c",
            _steps(_step(1, _ev_key(1, 44, 0, ",", 0, 0, False, ",", ","))),
            _scan(1, _evlist(_ev_key(1, 44, 0, ",", 0, 0, False, ",", ","))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "2d",
            _steps(_step(1, _ev_key(1, 45, 0, "-", 0, 0, False, "-", "-"))),
            _scan(1, _evlist(_ev_key(1, 45, 0, "-", 0, 0, False, "-", "-"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "2e",
            _steps(_step(1, _ev_key(1, 46, 0, ".", 0, 0, False, ".", "."))),
            _scan(1, _evlist(_ev_key(1, 46, 0, ".", 0, 0, False, ".", "."))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "2f",
            _steps(_step(1, _ev_key(1, 47, 0, "/", 0, 0, False, "/", "/"))),
            _scan(1, _evlist(_ev_key(1, 47, 0, "/", 0, 0, False, "/", "/"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "30",
            _steps(_step(1, _ev_key(1, 48, 0, "0", 0, 0, False, "0", "0"))),
            _scan(1, _evlist(_ev_key(1, 48, 0, "0", 0, 0, False, "0", "0"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "31",
            _steps(_step(1, _ev_key(1, 49, 0, "1", 0, 0, False, "1", "1"))),
            _scan(1, _evlist(_ev_key(1, 49, 0, "1", 0, 0, False, "1", "1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "32",
            _steps(_step(1, _ev_key(1, 50, 0, "2", 0, 0, False, "2", "2"))),
            _scan(1, _evlist(_ev_key(1, 50, 0, "2", 0, 0, False, "2", "2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "33",
            _steps(_step(1, _ev_key(1, 51, 0, "3", 0, 0, False, "3", "3"))),
            _scan(1, _evlist(_ev_key(1, 51, 0, "3", 0, 0, False, "3", "3"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "34",
            _steps(_step(1, _ev_key(1, 52, 0, "4", 0, 0, False, "4", "4"))),
            _scan(1, _evlist(_ev_key(1, 52, 0, "4", 0, 0, False, "4", "4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "35",
            _steps(_step(1, _ev_key(1, 53, 0, "5", 0, 0, False, "5", "5"))),
            _scan(1, _evlist(_ev_key(1, 53, 0, "5", 0, 0, False, "5", "5"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "36",
            _steps(_step(1, _ev_key(1, 54, 0, "6", 0, 0, False, "6", "6"))),
            _scan(1, _evlist(_ev_key(1, 54, 0, "6", 0, 0, False, "6", "6"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "37",
            _steps(_step(1, _ev_key(1, 55, 0, "7", 0, 0, False, "7", "7"))),
            _scan(1, _evlist(_ev_key(1, 55, 0, "7", 0, 0, False, "7", "7"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "38",
            _steps(_step(1, _ev_key(1, 56, 0, "8", 0, 0, False, "8", "8"))),
            _scan(1, _evlist(_ev_key(1, 56, 0, "8", 0, 0, False, "8", "8"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "39",
            _steps(_step(1, _ev_key(1, 57, 0, "9", 0, 0, False, "9", "9"))),
            _scan(1, _evlist(_ev_key(1, 57, 0, "9", 0, 0, False, "9", "9"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "3a",
            _steps(_step(1, _ev_key(1, 58, 0, ":", 0, 0, False, ":", ":"))),
            _scan(1, _evlist(_ev_key(1, 58, 0, ":", 0, 0, False, ":", ":"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "3b",
            _steps(_step(1, _ev_key(1, 59, 0, ";", 0, 0, False, ";", ";"))),
            _scan(1, _evlist(_ev_key(1, 59, 0, ";", 0, 0, False, ";", ";"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "3c",
            _steps(_step(1, _ev_key(1, 60, 0, "<", 0, 0, False, "<", "<"))),
            _scan(1, _evlist(_ev_key(1, 60, 0, "<", 0, 0, False, "<", "<"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "3d",
            _steps(_step(1, _ev_key(1, 61, 0, "=", 0, 0, False, "=", "="))),
            _scan(1, _evlist(_ev_key(1, 61, 0, "=", 0, 0, False, "=", "="))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "3e",
            _steps(_step(1, _ev_key(1, 62, 0, ">", 0, 0, False, ">", ">"))),
            _scan(1, _evlist(_ev_key(1, 62, 0, ">", 0, 0, False, ">", ">"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "3f",
            _steps(_step(1, _ev_key(1, 63, 0, "?", 0, 0, False, "?", "?"))),
            _scan(1, _evlist(_ev_key(1, 63, 0, "?", 0, 0, False, "?", "?"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "40",
            _steps(_step(1, _ev_key(1, 64, 0, "@", 0, 0, False, "@", "@"))),
            _scan(1, _evlist(_ev_key(1, 64, 0, "@", 0, 0, False, "@", "@"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "41",
            _steps(_step(1, _ev_key(1, 97, 1, "A", 65, 0, False, "A", "shift+a"))),
            _scan(1, _evlist(_ev_key(1, 97, 1, "A", 65, 0, False, "A", "shift+a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "42",
            _steps(_step(1, _ev_key(1, 98, 1, "B", 66, 0, False, "B", "shift+b"))),
            _scan(1, _evlist(_ev_key(1, 98, 1, "B", 66, 0, False, "B", "shift+b"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "43",
            _steps(_step(1, _ev_key(1, 99, 1, "C", 67, 0, False, "C", "shift+c"))),
            _scan(1, _evlist(_ev_key(1, 99, 1, "C", 67, 0, False, "C", "shift+c"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "44",
            _steps(_step(1, _ev_key(1, 100, 1, "D", 68, 0, False, "D", "shift+d"))),
            _scan(1, _evlist(_ev_key(1, 100, 1, "D", 68, 0, False, "D", "shift+d"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "45",
            _steps(_step(1, _ev_key(1, 101, 1, "E", 69, 0, False, "E", "shift+e"))),
            _scan(1, _evlist(_ev_key(1, 101, 1, "E", 69, 0, False, "E", "shift+e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "46",
            _steps(_step(1, _ev_key(1, 102, 1, "F", 70, 0, False, "F", "shift+f"))),
            _scan(1, _evlist(_ev_key(1, 102, 1, "F", 70, 0, False, "F", "shift+f"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "47",
            _steps(_step(1, _ev_key(1, 103, 1, "G", 71, 0, False, "G", "shift+g"))),
            _scan(1, _evlist(_ev_key(1, 103, 1, "G", 71, 0, False, "G", "shift+g"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "48",
            _steps(_step(1, _ev_key(1, 104, 1, "H", 72, 0, False, "H", "shift+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 1, "H", 72, 0, False, "H", "shift+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "49",
            _steps(_step(1, _ev_key(1, 105, 1, "I", 73, 0, False, "I", "shift+i"))),
            _scan(1, _evlist(_ev_key(1, 105, 1, "I", 73, 0, False, "I", "shift+i"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "4a",
            _steps(_step(1, _ev_key(1, 106, 1, "J", 74, 0, False, "J", "shift+j"))),
            _scan(1, _evlist(_ev_key(1, 106, 1, "J", 74, 0, False, "J", "shift+j"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "4b",
            _steps(_step(1, _ev_key(1, 107, 1, "K", 75, 0, False, "K", "shift+k"))),
            _scan(1, _evlist(_ev_key(1, 107, 1, "K", 75, 0, False, "K", "shift+k"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "4c",
            _steps(_step(1, _ev_key(1, 108, 1, "L", 76, 0, False, "L", "shift+l"))),
            _scan(1, _evlist(_ev_key(1, 108, 1, "L", 76, 0, False, "L", "shift+l"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "4d",
            _steps(_step(1, _ev_key(1, 109, 1, "M", 77, 0, False, "M", "shift+m"))),
            _scan(1, _evlist(_ev_key(1, 109, 1, "M", 77, 0, False, "M", "shift+m"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "4e",
            _steps(_step(1, _ev_key(1, 110, 1, "N", 78, 0, False, "N", "shift+n"))),
            _scan(1, _evlist(_ev_key(1, 110, 1, "N", 78, 0, False, "N", "shift+n"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "4f",
            _steps(_step(1, _ev_key(1, 111, 1, "O", 79, 0, False, "O", "shift+o"))),
            _scan(1, _evlist(_ev_key(1, 111, 1, "O", 79, 0, False, "O", "shift+o"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "50",
            _steps(_step(1, _ev_key(1, 112, 1, "P", 80, 0, False, "P", "shift+p"))),
            _scan(1, _evlist(_ev_key(1, 112, 1, "P", 80, 0, False, "P", "shift+p"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "51",
            _steps(_step(1, _ev_key(1, 113, 1, "Q", 81, 0, False, "Q", "shift+q"))),
            _scan(1, _evlist(_ev_key(1, 113, 1, "Q", 81, 0, False, "Q", "shift+q"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "52",
            _steps(_step(1, _ev_key(1, 114, 1, "R", 82, 0, False, "R", "shift+r"))),
            _scan(1, _evlist(_ev_key(1, 114, 1, "R", 82, 0, False, "R", "shift+r"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "53",
            _steps(_step(1, _ev_key(1, 115, 1, "S", 83, 0, False, "S", "shift+s"))),
            _scan(1, _evlist(_ev_key(1, 115, 1, "S", 83, 0, False, "S", "shift+s"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "54",
            _steps(_step(1, _ev_key(1, 116, 1, "T", 84, 0, False, "T", "shift+t"))),
            _scan(1, _evlist(_ev_key(1, 116, 1, "T", 84, 0, False, "T", "shift+t"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "55",
            _steps(_step(1, _ev_key(1, 117, 1, "U", 85, 0, False, "U", "shift+u"))),
            _scan(1, _evlist(_ev_key(1, 117, 1, "U", 85, 0, False, "U", "shift+u"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "56",
            _steps(_step(1, _ev_key(1, 118, 1, "V", 86, 0, False, "V", "shift+v"))),
            _scan(1, _evlist(_ev_key(1, 118, 1, "V", 86, 0, False, "V", "shift+v"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "57",
            _steps(_step(1, _ev_key(1, 119, 1, "W", 87, 0, False, "W", "shift+w"))),
            _scan(1, _evlist(_ev_key(1, 119, 1, "W", 87, 0, False, "W", "shift+w"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "58",
            _steps(_step(1, _ev_key(1, 120, 1, "X", 88, 0, False, "X", "shift+x"))),
            _scan(1, _evlist(_ev_key(1, 120, 1, "X", 88, 0, False, "X", "shift+x"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "59",
            _steps(_step(1, _ev_key(1, 121, 1, "Y", 89, 0, False, "Y", "shift+y"))),
            _scan(1, _evlist(_ev_key(1, 121, 1, "Y", 89, 0, False, "Y", "shift+y"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "5a",
            _steps(_step(1, _ev_key(1, 122, 1, "Z", 90, 0, False, "Z", "shift+z"))),
            _scan(1, _evlist(_ev_key(1, 122, 1, "Z", 90, 0, False, "Z", "shift+z"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "5b",
            _steps(_step(1, _ev_key(1, 91, 0, "[", 0, 0, False, "[", "["))),
            _scan(1, _evlist(_ev_key(1, 91, 0, "[", 0, 0, False, "[", "["))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "5c",
            _steps(_step(1, _ev_key(1, 92, 0, "\\", 0, 0, False, "\\", "\\"))),
            _scan(1, _evlist(_ev_key(1, 92, 0, "\\", 0, 0, False, "\\", "\\"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "5d",
            _steps(_step(1, _ev_key(1, 93, 0, "]", 0, 0, False, "]", "]"))),
            _scan(1, _evlist(_ev_key(1, 93, 0, "]", 0, 0, False, "]", "]"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "5e",
            _steps(_step(1, _ev_key(1, 94, 0, "^", 0, 0, False, "^", "^"))),
            _scan(1, _evlist(_ev_key(1, 94, 0, "^", 0, 0, False, "^", "^"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "5f",
            _steps(_step(1, _ev_key(1, 95, 0, "_", 0, 0, False, "_", "_"))),
            _scan(1, _evlist(_ev_key(1, 95, 0, "_", 0, 0, False, "_", "_"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "60",
            _steps(_step(1, _ev_key(1, 96, 0, "`", 0, 0, False, "`", "`"))),
            _scan(1, _evlist(_ev_key(1, 96, 0, "`", 0, 0, False, "`", "`"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "61",
            _steps(_step(1, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"))),
            _scan(1, _evlist(_ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "62",
            _steps(_step(1, _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b"))),
            _scan(1, _evlist(_ev_key(1, 98, 0, "b", 0, 0, False, "b", "b"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "63",
            _steps(_step(1, _ev_key(1, 99, 0, "c", 0, 0, False, "c", "c"))),
            _scan(1, _evlist(_ev_key(1, 99, 0, "c", 0, 0, False, "c", "c"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "64",
            _steps(_step(1, _ev_key(1, 100, 0, "d", 0, 0, False, "d", "d"))),
            _scan(1, _evlist(_ev_key(1, 100, 0, "d", 0, 0, False, "d", "d"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "65",
            _steps(_step(1, _ev_key(1, 101, 0, "e", 0, 0, False, "e", "e"))),
            _scan(1, _evlist(_ev_key(1, 101, 0, "e", 0, 0, False, "e", "e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "66",
            _steps(_step(1, _ev_key(1, 102, 0, "f", 0, 0, False, "f", "f"))),
            _scan(1, _evlist(_ev_key(1, 102, 0, "f", 0, 0, False, "f", "f"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "67",
            _steps(_step(1, _ev_key(1, 103, 0, "g", 0, 0, False, "g", "g"))),
            _scan(1, _evlist(_ev_key(1, 103, 0, "g", 0, 0, False, "g", "g"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "68",
            _steps(_step(1, _ev_key(1, 104, 0, "h", 0, 0, False, "h", "h"))),
            _scan(1, _evlist(_ev_key(1, 104, 0, "h", 0, 0, False, "h", "h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "69",
            _steps(_step(1, _ev_key(1, 105, 0, "i", 0, 0, False, "i", "i"))),
            _scan(1, _evlist(_ev_key(1, 105, 0, "i", 0, 0, False, "i", "i"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "6a",
            _steps(_step(1, _ev_key(1, 106, 0, "j", 0, 0, False, "j", "j"))),
            _scan(1, _evlist(_ev_key(1, 106, 0, "j", 0, 0, False, "j", "j"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "6b",
            _steps(_step(1, _ev_key(1, 107, 0, "k", 0, 0, False, "k", "k"))),
            _scan(1, _evlist(_ev_key(1, 107, 0, "k", 0, 0, False, "k", "k"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "6c",
            _steps(_step(1, _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l"))),
            _scan(1, _evlist(_ev_key(1, 108, 0, "l", 0, 0, False, "l", "l"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "6d",
            _steps(_step(1, _ev_key(1, 109, 0, "m", 0, 0, False, "m", "m"))),
            _scan(1, _evlist(_ev_key(1, 109, 0, "m", 0, 0, False, "m", "m"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "6e",
            _steps(_step(1, _ev_key(1, 110, 0, "n", 0, 0, False, "n", "n"))),
            _scan(1, _evlist(_ev_key(1, 110, 0, "n", 0, 0, False, "n", "n"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "6f",
            _steps(_step(1, _ev_key(1, 111, 0, "o", 0, 0, False, "o", "o"))),
            _scan(1, _evlist(_ev_key(1, 111, 0, "o", 0, 0, False, "o", "o"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "70",
            _steps(_step(1, _ev_key(1, 112, 0, "p", 0, 0, False, "p", "p"))),
            _scan(1, _evlist(_ev_key(1, 112, 0, "p", 0, 0, False, "p", "p"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "71",
            _steps(_step(1, _ev_key(1, 113, 0, "q", 0, 0, False, "q", "q"))),
            _scan(1, _evlist(_ev_key(1, 113, 0, "q", 0, 0, False, "q", "q"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "72",
            _steps(_step(1, _ev_key(1, 114, 0, "r", 0, 0, False, "r", "r"))),
            _scan(1, _evlist(_ev_key(1, 114, 0, "r", 0, 0, False, "r", "r"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "73",
            _steps(_step(1, _ev_key(1, 115, 0, "s", 0, 0, False, "s", "s"))),
            _scan(1, _evlist(_ev_key(1, 115, 0, "s", 0, 0, False, "s", "s"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "74",
            _steps(_step(1, _ev_key(1, 116, 0, "t", 0, 0, False, "t", "t"))),
            _scan(1, _evlist(_ev_key(1, 116, 0, "t", 0, 0, False, "t", "t"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "75",
            _steps(_step(1, _ev_key(1, 117, 0, "u", 0, 0, False, "u", "u"))),
            _scan(1, _evlist(_ev_key(1, 117, 0, "u", 0, 0, False, "u", "u"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "76",
            _steps(_step(1, _ev_key(1, 118, 0, "v", 0, 0, False, "v", "v"))),
            _scan(1, _evlist(_ev_key(1, 118, 0, "v", 0, 0, False, "v", "v"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "77",
            _steps(_step(1, _ev_key(1, 119, 0, "w", 0, 0, False, "w", "w"))),
            _scan(1, _evlist(_ev_key(1, 119, 0, "w", 0, 0, False, "w", "w"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "78",
            _steps(_step(1, _ev_key(1, 120, 0, "x", 0, 0, False, "x", "x"))),
            _scan(1, _evlist(_ev_key(1, 120, 0, "x", 0, 0, False, "x", "x"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "79",
            _steps(_step(1, _ev_key(1, 121, 0, "y", 0, 0, False, "y", "y"))),
            _scan(1, _evlist(_ev_key(1, 121, 0, "y", 0, 0, False, "y", "y"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7a",
            _steps(_step(1, _ev_key(1, 122, 0, "z", 0, 0, False, "z", "z"))),
            _scan(1, _evlist(_ev_key(1, 122, 0, "z", 0, 0, False, "z", "z"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7b",
            _steps(_step(1, _ev_key(1, 123, 0, "{", 0, 0, False, "{", "{"))),
            _scan(1, _evlist(_ev_key(1, 123, 0, "{", 0, 0, False, "{", "{"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7c",
            _steps(_step(1, _ev_key(1, 124, 0, "|", 0, 0, False, "|", "|"))),
            _scan(1, _evlist(_ev_key(1, 124, 0, "|", 0, 0, False, "|", "|"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7d",
            _steps(_step(1, _ev_key(1, 125, 0, "}", 0, 0, False, "}", "}"))),
            _scan(1, _evlist(_ev_key(1, 125, 0, "}", 0, 0, False, "}", "}"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7e",
            _steps(_step(1, _ev_key(1, 126, 0, "~", 0, 0, False, "~", "~"))),
            _scan(1, _evlist(_ev_key(1, 126, 0, "~", 0, 0, False, "~", "~"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_esc_prefix_cases() raises -> List[W13Case]:
    """decode/esc_prefix.json: ESC followed by every ASCII byte plus ESC-ESC and ESC+UTF-8.
    """
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b01",
            _steps(
                _step(2, _ev_key(1, 97, 6, "", 0, 0, False, "ctrl+alt+a", "ctrl+alt+a"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 97, 6, "", 0, 0, False, "ctrl+alt+a", "ctrl+alt+a")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b02",
            _steps(
                _step(2, _ev_key(1, 98, 6, "", 0, 0, False, "ctrl+alt+b", "ctrl+alt+b"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 98, 6, "", 0, 0, False, "ctrl+alt+b", "ctrl+alt+b")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b03",
            _steps(
                _step(2, _ev_key(1, 99, 6, "", 0, 0, False, "ctrl+alt+c", "ctrl+alt+c"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 99, 6, "", 0, 0, False, "ctrl+alt+c", "ctrl+alt+c")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b04",
            _steps(
                _step(
                    2, _ev_key(1, 100, 6, "", 0, 0, False, "ctrl+alt+d", "ctrl+alt+d")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 100, 6, "", 0, 0, False, "ctrl+alt+d", "ctrl+alt+d")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b05",
            _steps(
                _step(
                    2, _ev_key(1, 101, 6, "", 0, 0, False, "ctrl+alt+e", "ctrl+alt+e")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 101, 6, "", 0, 0, False, "ctrl+alt+e", "ctrl+alt+e")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b06",
            _steps(
                _step(
                    2, _ev_key(1, 102, 6, "", 0, 0, False, "ctrl+alt+f", "ctrl+alt+f")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 102, 6, "", 0, 0, False, "ctrl+alt+f", "ctrl+alt+f")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b07",
            _steps(
                _step(
                    2, _ev_key(1, 103, 6, "", 0, 0, False, "ctrl+alt+g", "ctrl+alt+g")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 103, 6, "", 0, 0, False, "ctrl+alt+g", "ctrl+alt+g")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0a",
            _steps(
                _step(
                    2, _ev_key(1, 106, 6, "", 0, 0, False, "ctrl+alt+j", "ctrl+alt+j")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 106, 6, "", 0, 0, False, "ctrl+alt+j", "ctrl+alt+j")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0b",
            _steps(
                _step(
                    2, _ev_key(1, 107, 6, "", 0, 0, False, "ctrl+alt+k", "ctrl+alt+k")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 107, 6, "", 0, 0, False, "ctrl+alt+k", "ctrl+alt+k")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0c",
            _steps(
                _step(
                    2, _ev_key(1, 108, 6, "", 0, 0, False, "ctrl+alt+l", "ctrl+alt+l")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 108, 6, "", 0, 0, False, "ctrl+alt+l", "ctrl+alt+l")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0e",
            _steps(
                _step(
                    2, _ev_key(1, 110, 6, "", 0, 0, False, "ctrl+alt+n", "ctrl+alt+n")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 110, 6, "", 0, 0, False, "ctrl+alt+n", "ctrl+alt+n")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0f",
            _steps(
                _step(
                    2, _ev_key(1, 111, 6, "", 0, 0, False, "ctrl+alt+o", "ctrl+alt+o")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 111, 6, "", 0, 0, False, "ctrl+alt+o", "ctrl+alt+o")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b10",
            _steps(
                _step(
                    2, _ev_key(1, 112, 6, "", 0, 0, False, "ctrl+alt+p", "ctrl+alt+p")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 112, 6, "", 0, 0, False, "ctrl+alt+p", "ctrl+alt+p")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b11",
            _steps(
                _step(
                    2, _ev_key(1, 113, 6, "", 0, 0, False, "ctrl+alt+q", "ctrl+alt+q")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 113, 6, "", 0, 0, False, "ctrl+alt+q", "ctrl+alt+q")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b12",
            _steps(
                _step(
                    2, _ev_key(1, 114, 6, "", 0, 0, False, "ctrl+alt+r", "ctrl+alt+r")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 114, 6, "", 0, 0, False, "ctrl+alt+r", "ctrl+alt+r")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b13",
            _steps(
                _step(
                    2, _ev_key(1, 115, 6, "", 0, 0, False, "ctrl+alt+s", "ctrl+alt+s")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 115, 6, "", 0, 0, False, "ctrl+alt+s", "ctrl+alt+s")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b14",
            _steps(
                _step(
                    2, _ev_key(1, 116, 6, "", 0, 0, False, "ctrl+alt+t", "ctrl+alt+t")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 116, 6, "", 0, 0, False, "ctrl+alt+t", "ctrl+alt+t")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b15",
            _steps(
                _step(
                    2, _ev_key(1, 117, 6, "", 0, 0, False, "ctrl+alt+u", "ctrl+alt+u")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 117, 6, "", 0, 0, False, "ctrl+alt+u", "ctrl+alt+u")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b16",
            _steps(
                _step(
                    2, _ev_key(1, 118, 6, "", 0, 0, False, "ctrl+alt+v", "ctrl+alt+v")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 118, 6, "", 0, 0, False, "ctrl+alt+v", "ctrl+alt+v")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b17",
            _steps(
                _step(
                    2, _ev_key(1, 119, 6, "", 0, 0, False, "ctrl+alt+w", "ctrl+alt+w")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 119, 6, "", 0, 0, False, "ctrl+alt+w", "ctrl+alt+w")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b18",
            _steps(
                _step(
                    2, _ev_key(1, 120, 6, "", 0, 0, False, "ctrl+alt+x", "ctrl+alt+x")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 120, 6, "", 0, 0, False, "ctrl+alt+x", "ctrl+alt+x")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b19",
            _steps(
                _step(
                    2, _ev_key(1, 121, 6, "", 0, 0, False, "ctrl+alt+y", "ctrl+alt+y")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 121, 6, "", 0, 0, False, "ctrl+alt+y", "ctrl+alt+y")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1a",
            _steps(
                _step(
                    2, _ev_key(1, 122, 6, "", 0, 0, False, "ctrl+alt+z", "ctrl+alt+z")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 122, 6, "", 0, 0, False, "ctrl+alt+z", "ctrl+alt+z")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1b",
            _steps(_step(2, _ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1c",
            _steps(
                _step(
                    2, _ev_key(1, 92, 6, "", 0, 0, False, "ctrl+alt+\\", "ctrl+alt+\\")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 92, 6, "", 0, 0, False, "ctrl+alt+\\", "ctrl+alt+\\")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1d",
            _steps(
                _step(2, _ev_key(1, 93, 6, "", 0, 0, False, "ctrl+alt+]", "ctrl+alt+]"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 93, 6, "", 0, 0, False, "ctrl+alt+]", "ctrl+alt+]")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1e",
            _steps(
                _step(2, _ev_key(1, 94, 6, "", 0, 0, False, "ctrl+alt+^", "ctrl+alt+^"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 94, 6, "", 0, 0, False, "ctrl+alt+^", "ctrl+alt+^")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1f",
            _steps(
                _step(2, _ev_key(1, 95, 6, "", 0, 0, False, "ctrl+alt+_", "ctrl+alt+_"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 95, 6, "", 0, 0, False, "ctrl+alt+_", "ctrl+alt+_")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b20",
            _steps(
                _step(2, _ev_key(1, 32, 2, "", 0, 0, False, "alt+space", "alt+space"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 32, 2, "", 0, 0, False, "alt+space", "alt+space"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b21",
            _steps(_step(2, _ev_key(1, 33, 2, "", 0, 0, False, "alt+!", "alt+!"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 33, 2, "", 0, 0, False, "alt+!", "alt+!"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b22",
            _steps(_step(2, _ev_key(1, 34, 2, "", 0, 0, False, 'alt+"', 'alt+"'))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 34, 2, "", 0, 0, False, 'alt+"', 'alt+"'))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b23",
            _steps(_step(2, _ev_key(1, 35, 2, "", 0, 0, False, "alt+#", "alt+#"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 35, 2, "", 0, 0, False, "alt+#", "alt+#"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b24",
            _steps(_step(2, _ev_key(1, 36, 2, "", 0, 0, False, "alt+$", "alt+$"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 36, 2, "", 0, 0, False, "alt+$", "alt+$"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b25",
            _steps(_step(2, _ev_key(1, 37, 2, "", 0, 0, False, "alt+%", "alt+%"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 37, 2, "", 0, 0, False, "alt+%", "alt+%"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b26",
            _steps(_step(2, _ev_key(1, 38, 2, "", 0, 0, False, "alt+&", "alt+&"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 38, 2, "", 0, 0, False, "alt+&", "alt+&"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b27",
            _steps(_step(2, _ev_key(1, 39, 2, "", 0, 0, False, "alt+'", "alt+'"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 39, 2, "", 0, 0, False, "alt+'", "alt+'"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b28",
            _steps(_step(2, _ev_key(1, 40, 2, "", 0, 0, False, "alt+(", "alt+("))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 40, 2, "", 0, 0, False, "alt+(", "alt+("))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b29",
            _steps(_step(2, _ev_key(1, 41, 2, "", 0, 0, False, "alt+)", "alt+)"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 41, 2, "", 0, 0, False, "alt+)", "alt+)"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b2a",
            _steps(_step(2, _ev_key(1, 42, 2, "", 0, 0, False, "alt+*", "alt+*"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 42, 2, "", 0, 0, False, "alt+*", "alt+*"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b2b",
            _steps(_step(2, _ev_key(1, 43, 2, "", 0, 0, False, "alt++", "alt++"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 43, 2, "", 0, 0, False, "alt++", "alt++"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b2c",
            _steps(_step(2, _ev_key(1, 44, 2, "", 0, 0, False, "alt+,", "alt+,"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 44, 2, "", 0, 0, False, "alt+,", "alt+,"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b2d",
            _steps(_step(2, _ev_key(1, 45, 2, "", 0, 0, False, "alt+-", "alt+-"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 45, 2, "", 0, 0, False, "alt+-", "alt+-"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b2e",
            _steps(_step(2, _ev_key(1, 46, 2, "", 0, 0, False, "alt+.", "alt+."))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 46, 2, "", 0, 0, False, "alt+.", "alt+."))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b2f",
            _steps(_step(2, _ev_key(1, 47, 2, "", 0, 0, False, "alt+/", "alt+/"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 47, 2, "", 0, 0, False, "alt+/", "alt+/"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b30",
            _steps(_step(2, _ev_key(1, 48, 2, "", 0, 0, False, "alt+0", "alt+0"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 48, 2, "", 0, 0, False, "alt+0", "alt+0"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b31",
            _steps(_step(2, _ev_key(1, 49, 2, "", 0, 0, False, "alt+1", "alt+1"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 49, 2, "", 0, 0, False, "alt+1", "alt+1"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b32",
            _steps(_step(2, _ev_key(1, 50, 2, "", 0, 0, False, "alt+2", "alt+2"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 50, 2, "", 0, 0, False, "alt+2", "alt+2"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b33",
            _steps(_step(2, _ev_key(1, 51, 2, "", 0, 0, False, "alt+3", "alt+3"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 51, 2, "", 0, 0, False, "alt+3", "alt+3"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b34",
            _steps(_step(2, _ev_key(1, 52, 2, "", 0, 0, False, "alt+4", "alt+4"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 52, 2, "", 0, 0, False, "alt+4", "alt+4"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b35",
            _steps(_step(2, _ev_key(1, 53, 2, "", 0, 0, False, "alt+5", "alt+5"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 53, 2, "", 0, 0, False, "alt+5", "alt+5"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b36",
            _steps(_step(2, _ev_key(1, 54, 2, "", 0, 0, False, "alt+6", "alt+6"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 54, 2, "", 0, 0, False, "alt+6", "alt+6"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b37",
            _steps(_step(2, _ev_key(1, 55, 2, "", 0, 0, False, "alt+7", "alt+7"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 55, 2, "", 0, 0, False, "alt+7", "alt+7"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b38",
            _steps(_step(2, _ev_key(1, 56, 2, "", 0, 0, False, "alt+8", "alt+8"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 56, 2, "", 0, 0, False, "alt+8", "alt+8"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b39",
            _steps(_step(2, _ev_key(1, 57, 2, "", 0, 0, False, "alt+9", "alt+9"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 57, 2, "", 0, 0, False, "alt+9", "alt+9"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b3a",
            _steps(_step(2, _ev_key(1, 58, 2, "", 0, 0, False, "alt+:", "alt+:"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 58, 2, "", 0, 0, False, "alt+:", "alt+:"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b3b",
            _steps(_step(2, _ev_key(1, 59, 2, "", 0, 0, False, "alt+;", "alt+;"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 59, 2, "", 0, 0, False, "alt+;", "alt+;"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b3c",
            _steps(_step(2, _ev_key(1, 60, 2, "", 0, 0, False, "alt+<", "alt+<"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 60, 2, "", 0, 0, False, "alt+<", "alt+<"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b3d",
            _steps(_step(2, _ev_key(1, 61, 2, "", 0, 0, False, "alt+=", "alt+="))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 61, 2, "", 0, 0, False, "alt+=", "alt+="))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b3e",
            _steps(_step(2, _ev_key(1, 62, 2, "", 0, 0, False, "alt+>", "alt+>"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 62, 2, "", 0, 0, False, "alt+>", "alt+>"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b3f",
            _steps(_step(2, _ev_key(1, 63, 2, "", 0, 0, False, "alt+?", "alt+?"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 63, 2, "", 0, 0, False, "alt+?", "alt+?"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b40",
            _steps(_step(2, _ev_key(1, 64, 2, "", 0, 0, False, "alt+@", "alt+@"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 64, 2, "", 0, 0, False, "alt+@", "alt+@"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b41",
            _steps(
                _step(
                    2, _ev_key(1, 97, 3, "", 65, 0, False, "alt+shift+a", "alt+shift+a")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 97, 3, "", 65, 0, False, "alt+shift+a", "alt+shift+a")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b42",
            _steps(
                _step(
                    2, _ev_key(1, 98, 3, "", 66, 0, False, "alt+shift+b", "alt+shift+b")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 98, 3, "", 66, 0, False, "alt+shift+b", "alt+shift+b")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b43",
            _steps(
                _step(
                    2, _ev_key(1, 99, 3, "", 67, 0, False, "alt+shift+c", "alt+shift+c")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 99, 3, "", 67, 0, False, "alt+shift+c", "alt+shift+c")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b44",
            _steps(
                _step(
                    2,
                    _ev_key(1, 100, 3, "", 68, 0, False, "alt+shift+d", "alt+shift+d"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 100, 3, "", 68, 0, False, "alt+shift+d", "alt+shift+d")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b45",
            _steps(
                _step(
                    2,
                    _ev_key(1, 101, 3, "", 69, 0, False, "alt+shift+e", "alt+shift+e"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 101, 3, "", 69, 0, False, "alt+shift+e", "alt+shift+e")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b46",
            _steps(
                _step(
                    2,
                    _ev_key(1, 102, 3, "", 70, 0, False, "alt+shift+f", "alt+shift+f"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 102, 3, "", 70, 0, False, "alt+shift+f", "alt+shift+f")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b47",
            _steps(
                _step(
                    2,
                    _ev_key(1, 103, 3, "", 71, 0, False, "alt+shift+g", "alt+shift+g"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 103, 3, "", 71, 0, False, "alt+shift+g", "alt+shift+g")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b48",
            _steps(
                _step(
                    2,
                    _ev_key(1, 104, 3, "", 72, 0, False, "alt+shift+h", "alt+shift+h"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 3, "", 72, 0, False, "alt+shift+h", "alt+shift+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b49",
            _steps(
                _step(
                    2,
                    _ev_key(1, 105, 3, "", 73, 0, False, "alt+shift+i", "alt+shift+i"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 105, 3, "", 73, 0, False, "alt+shift+i", "alt+shift+i")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4a",
            _steps(
                _step(
                    2,
                    _ev_key(1, 106, 3, "", 74, 0, False, "alt+shift+j", "alt+shift+j"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 106, 3, "", 74, 0, False, "alt+shift+j", "alt+shift+j")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4b",
            _steps(
                _step(
                    2,
                    _ev_key(1, 107, 3, "", 75, 0, False, "alt+shift+k", "alt+shift+k"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 107, 3, "", 75, 0, False, "alt+shift+k", "alt+shift+k")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4c",
            _steps(
                _step(
                    2,
                    _ev_key(1, 108, 3, "", 76, 0, False, "alt+shift+l", "alt+shift+l"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 108, 3, "", 76, 0, False, "alt+shift+l", "alt+shift+l")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4d",
            _steps(
                _step(
                    2,
                    _ev_key(1, 109, 3, "", 77, 0, False, "alt+shift+m", "alt+shift+m"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 109, 3, "", 77, 0, False, "alt+shift+m", "alt+shift+m")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4e",
            _steps(
                _step(
                    2,
                    _ev_key(1, 110, 3, "", 78, 0, False, "alt+shift+n", "alt+shift+n"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 110, 3, "", 78, 0, False, "alt+shift+n", "alt+shift+n")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f",
            _steps(
                _step(
                    2, _ev_key(1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b50",
            _steps(
                _step(
                    2, _ev_key(1, 112, 3, "", 0, 0, False, "alt+shift+p", "alt+shift+p")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 112, 3, "", 0, 0, False, "alt+shift+p", "alt+shift+p")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b51",
            _steps(
                _step(
                    2,
                    _ev_key(1, 113, 3, "", 81, 0, False, "alt+shift+q", "alt+shift+q"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 113, 3, "", 81, 0, False, "alt+shift+q", "alt+shift+q")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b52",
            _steps(
                _step(
                    2,
                    _ev_key(1, 114, 3, "", 82, 0, False, "alt+shift+r", "alt+shift+r"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 114, 3, "", 82, 0, False, "alt+shift+r", "alt+shift+r")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b53",
            _steps(
                _step(
                    2,
                    _ev_key(1, 115, 3, "", 83, 0, False, "alt+shift+s", "alt+shift+s"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 115, 3, "", 83, 0, False, "alt+shift+s", "alt+shift+s")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b54",
            _steps(
                _step(
                    2,
                    _ev_key(1, 116, 3, "", 84, 0, False, "alt+shift+t", "alt+shift+t"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 116, 3, "", 84, 0, False, "alt+shift+t", "alt+shift+t")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b55",
            _steps(
                _step(
                    2,
                    _ev_key(1, 117, 3, "", 85, 0, False, "alt+shift+u", "alt+shift+u"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 117, 3, "", 85, 0, False, "alt+shift+u", "alt+shift+u")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b56",
            _steps(
                _step(
                    2,
                    _ev_key(1, 118, 3, "", 86, 0, False, "alt+shift+v", "alt+shift+v"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 118, 3, "", 86, 0, False, "alt+shift+v", "alt+shift+v")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b57",
            _steps(
                _step(
                    2,
                    _ev_key(1, 119, 3, "", 87, 0, False, "alt+shift+w", "alt+shift+w"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 119, 3, "", 87, 0, False, "alt+shift+w", "alt+shift+w")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b58",
            _steps(
                _step(
                    2, _ev_key(1, 120, 3, "", 0, 0, False, "alt+shift+x", "alt+shift+x")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 120, 3, "", 0, 0, False, "alt+shift+x", "alt+shift+x")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b59",
            _steps(
                _step(
                    2,
                    _ev_key(1, 121, 3, "", 89, 0, False, "alt+shift+y", "alt+shift+y"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 121, 3, "", 89, 0, False, "alt+shift+y", "alt+shift+y")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5a",
            _steps(
                _step(
                    2,
                    _ev_key(1, 122, 3, "", 90, 0, False, "alt+shift+z", "alt+shift+z"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 122, 3, "", 90, 0, False, "alt+shift+z", "alt+shift+z")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b",
            _steps(_step(2, _ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5c",
            _steps(_step(2, _ev_key(1, 92, 2, "", 0, 0, False, "alt+\\", "alt+\\"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 92, 2, "", 0, 0, False, "alt+\\", "alt+\\"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5d",
            _steps(_step(2, _ev_key(1, 93, 2, "", 0, 0, False, "alt+]", "alt+]"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 93, 2, "", 0, 0, False, "alt+]", "alt+]"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5e",
            _steps(_step(2, _ev_key(1, 94, 2, "", 0, 0, False, "alt+^", "alt+^"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 94, 2, "", 0, 0, False, "alt+^", "alt+^"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5f",
            _steps(_step(2, _ev_key(1, 95, 2, "", 0, 0, False, "alt+_", "alt+_"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 95, 2, "", 0, 0, False, "alt+_", "alt+_"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b60",
            _steps(_step(2, _ev_key(1, 96, 2, "", 0, 0, False, "alt+`", "alt+`"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 96, 2, "", 0, 0, False, "alt+`", "alt+`"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b61",
            _steps(_step(2, _ev_key(1, 97, 2, "", 0, 0, False, "alt+a", "alt+a"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 97, 2, "", 0, 0, False, "alt+a", "alt+a"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b62",
            _steps(_step(2, _ev_key(1, 98, 2, "", 0, 0, False, "alt+b", "alt+b"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 98, 2, "", 0, 0, False, "alt+b", "alt+b"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b63",
            _steps(_step(2, _ev_key(1, 99, 2, "", 0, 0, False, "alt+c", "alt+c"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 99, 2, "", 0, 0, False, "alt+c", "alt+c"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b64",
            _steps(_step(2, _ev_key(1, 100, 2, "", 0, 0, False, "alt+d", "alt+d"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 100, 2, "", 0, 0, False, "alt+d", "alt+d"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b65",
            _steps(_step(2, _ev_key(1, 101, 2, "", 0, 0, False, "alt+e", "alt+e"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 101, 2, "", 0, 0, False, "alt+e", "alt+e"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b66",
            _steps(_step(2, _ev_key(1, 102, 2, "", 0, 0, False, "alt+f", "alt+f"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 102, 2, "", 0, 0, False, "alt+f", "alt+f"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b67",
            _steps(_step(2, _ev_key(1, 103, 2, "", 0, 0, False, "alt+g", "alt+g"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 103, 2, "", 0, 0, False, "alt+g", "alt+g"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b68",
            _steps(_step(2, _ev_key(1, 104, 2, "", 0, 0, False, "alt+h", "alt+h"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 104, 2, "", 0, 0, False, "alt+h", "alt+h"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b69",
            _steps(_step(2, _ev_key(1, 105, 2, "", 0, 0, False, "alt+i", "alt+i"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 105, 2, "", 0, 0, False, "alt+i", "alt+i"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b6a",
            _steps(_step(2, _ev_key(1, 106, 2, "", 0, 0, False, "alt+j", "alt+j"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 106, 2, "", 0, 0, False, "alt+j", "alt+j"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b6b",
            _steps(_step(2, _ev_key(1, 107, 2, "", 0, 0, False, "alt+k", "alt+k"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 107, 2, "", 0, 0, False, "alt+k", "alt+k"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b6c",
            _steps(_step(2, _ev_key(1, 108, 2, "", 0, 0, False, "alt+l", "alt+l"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 108, 2, "", 0, 0, False, "alt+l", "alt+l"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b6d",
            _steps(_step(2, _ev_key(1, 109, 2, "", 0, 0, False, "alt+m", "alt+m"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 109, 2, "", 0, 0, False, "alt+m", "alt+m"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b6e",
            _steps(_step(2, _ev_key(1, 110, 2, "", 0, 0, False, "alt+n", "alt+n"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 110, 2, "", 0, 0, False, "alt+n", "alt+n"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b6f",
            _steps(_step(2, _ev_key(1, 111, 2, "", 0, 0, False, "alt+o", "alt+o"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 111, 2, "", 0, 0, False, "alt+o", "alt+o"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b70",
            _steps(_step(2, _ev_key(1, 112, 2, "", 0, 0, False, "alt+p", "alt+p"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 112, 2, "", 0, 0, False, "alt+p", "alt+p"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b71",
            _steps(_step(2, _ev_key(1, 113, 2, "", 0, 0, False, "alt+q", "alt+q"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 113, 2, "", 0, 0, False, "alt+q", "alt+q"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b72",
            _steps(_step(2, _ev_key(1, 114, 2, "", 0, 0, False, "alt+r", "alt+r"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 114, 2, "", 0, 0, False, "alt+r", "alt+r"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b73",
            _steps(_step(2, _ev_key(1, 115, 2, "", 0, 0, False, "alt+s", "alt+s"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 115, 2, "", 0, 0, False, "alt+s", "alt+s"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b74",
            _steps(_step(2, _ev_key(1, 116, 2, "", 0, 0, False, "alt+t", "alt+t"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 116, 2, "", 0, 0, False, "alt+t", "alt+t"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b75",
            _steps(_step(2, _ev_key(1, 117, 2, "", 0, 0, False, "alt+u", "alt+u"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 117, 2, "", 0, 0, False, "alt+u", "alt+u"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b76",
            _steps(_step(2, _ev_key(1, 118, 2, "", 0, 0, False, "alt+v", "alt+v"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 118, 2, "", 0, 0, False, "alt+v", "alt+v"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b77",
            _steps(_step(2, _ev_key(1, 119, 2, "", 0, 0, False, "alt+w", "alt+w"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 119, 2, "", 0, 0, False, "alt+w", "alt+w"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b78",
            _steps(_step(2, _ev_key(1, 120, 2, "", 0, 0, False, "alt+x", "alt+x"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 120, 2, "", 0, 0, False, "alt+x", "alt+x"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b79",
            _steps(_step(2, _ev_key(1, 121, 2, "", 0, 0, False, "alt+y", "alt+y"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 121, 2, "", 0, 0, False, "alt+y", "alt+y"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7a",
            _steps(_step(2, _ev_key(1, 122, 2, "", 0, 0, False, "alt+z", "alt+z"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 122, 2, "", 0, 0, False, "alt+z", "alt+z"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7b",
            _steps(_step(2, _ev_key(1, 123, 2, "", 0, 0, False, "alt+{", "alt+{"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 123, 2, "", 0, 0, False, "alt+{", "alt+{"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7c",
            _steps(_step(2, _ev_key(1, 124, 2, "", 0, 0, False, "alt+|", "alt+|"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 124, 2, "", 0, 0, False, "alt+|", "alt+|"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7d",
            _steps(_step(2, _ev_key(1, 125, 2, "", 0, 0, False, "alt+}", "alt+}"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 125, 2, "", 0, 0, False, "alt+}", "alt+}"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7e",
            _steps(_step(2, _ev_key(1, 126, 2, "", 0, 0, False, "alt+~", "alt+~"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 126, 2, "", 0, 0, False, "alt+~", "alt+~"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1b",
            _steps(_step(2, _ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1b1b",
            _steps(_step(3, _ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            _scan(3, _evlist(_ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1b5b41",
            _steps(
                _step(4, _ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1b4f41",
            _steps(
                _step(4, _ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1bc3a9",
            _steps(
                _step(
                    3, _ev_key(1, 233, 2, "", 0, 0, False, "alt+\u00e9", "alt+\u00e9")
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 233, 2, "", 0, 0, False, "alt+\u00e9", "alt+\u00e9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1be29883",
            _steps(
                _step(
                    4, _ev_key(1, 9731, 2, "", 0, 0, False, "alt+\u2603", "alt+\u2603")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 9731, 2, "", 0, 0, False, "alt+\u2603", "alt+\u2603")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_high_bytes_cases() raises -> List[W13Case]:
    """decode/high_bytes.json: every single byte 0x80-0xFF and ESC+C1."""
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "80",
            _steps(
                _step(1, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "81",
            _steps(
                _step(1, _ev_key(1, 65, 6, "", 0, 0, False, "ctrl+alt+A", "ctrl+alt+A"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 65, 6, "", 0, 0, False, "ctrl+alt+A", "ctrl+alt+A")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "82",
            _steps(
                _step(1, _ev_key(1, 66, 6, "", 0, 0, False, "ctrl+alt+B", "ctrl+alt+B"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 66, 6, "", 0, 0, False, "ctrl+alt+B", "ctrl+alt+B")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "83",
            _steps(
                _step(1, _ev_key(1, 67, 6, "", 0, 0, False, "ctrl+alt+C", "ctrl+alt+C"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 67, 6, "", 0, 0, False, "ctrl+alt+C", "ctrl+alt+C")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "84",
            _steps(
                _step(1, _ev_key(1, 68, 6, "", 0, 0, False, "ctrl+alt+D", "ctrl+alt+D"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 68, 6, "", 0, 0, False, "ctrl+alt+D", "ctrl+alt+D")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "85",
            _steps(
                _step(1, _ev_key(1, 69, 6, "", 0, 0, False, "ctrl+alt+E", "ctrl+alt+E"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 69, 6, "", 0, 0, False, "ctrl+alt+E", "ctrl+alt+E")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "86",
            _steps(
                _step(1, _ev_key(1, 70, 6, "", 0, 0, False, "ctrl+alt+F", "ctrl+alt+F"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 70, 6, "", 0, 0, False, "ctrl+alt+F", "ctrl+alt+F")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "87",
            _steps(
                _step(1, _ev_key(1, 71, 6, "", 0, 0, False, "ctrl+alt+G", "ctrl+alt+G"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 71, 6, "", 0, 0, False, "ctrl+alt+G", "ctrl+alt+G")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "88",
            _steps(
                _step(1, _ev_key(1, 72, 6, "", 0, 0, False, "ctrl+alt+H", "ctrl+alt+H"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 72, 6, "", 0, 0, False, "ctrl+alt+H", "ctrl+alt+H")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "89",
            _steps(
                _step(1, _ev_key(1, 73, 6, "", 0, 0, False, "ctrl+alt+I", "ctrl+alt+I"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 73, 6, "", 0, 0, False, "ctrl+alt+I", "ctrl+alt+I")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8a",
            _steps(
                _step(1, _ev_key(1, 74, 6, "", 0, 0, False, "ctrl+alt+J", "ctrl+alt+J"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 74, 6, "", 0, 0, False, "ctrl+alt+J", "ctrl+alt+J")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8b",
            _steps(
                _step(1, _ev_key(1, 75, 6, "", 0, 0, False, "ctrl+alt+K", "ctrl+alt+K"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 75, 6, "", 0, 0, False, "ctrl+alt+K", "ctrl+alt+K")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8c",
            _steps(
                _step(1, _ev_key(1, 76, 6, "", 0, 0, False, "ctrl+alt+L", "ctrl+alt+L"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 76, 6, "", 0, 0, False, "ctrl+alt+L", "ctrl+alt+L")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8d",
            _steps(
                _step(1, _ev_key(1, 77, 6, "", 0, 0, False, "ctrl+alt+M", "ctrl+alt+M"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 77, 6, "", 0, 0, False, "ctrl+alt+M", "ctrl+alt+M")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8e",
            _steps(
                _step(1, _ev_key(1, 78, 6, "", 0, 0, False, "ctrl+alt+N", "ctrl+alt+N"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 78, 6, "", 0, 0, False, "ctrl+alt+N", "ctrl+alt+N")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8f",
            _steps(_step(1, _ev_unk(0, "8f"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "8f"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "90",
            _steps(_step(1, _ev_unk(0, "90"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "90"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "91",
            _steps(
                _step(1, _ev_key(1, 81, 6, "", 0, 0, False, "ctrl+alt+Q", "ctrl+alt+Q"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 81, 6, "", 0, 0, False, "ctrl+alt+Q", "ctrl+alt+Q")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "92",
            _steps(
                _step(1, _ev_key(1, 82, 6, "", 0, 0, False, "ctrl+alt+R", "ctrl+alt+R"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 82, 6, "", 0, 0, False, "ctrl+alt+R", "ctrl+alt+R")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "93",
            _steps(
                _step(1, _ev_key(1, 83, 6, "", 0, 0, False, "ctrl+alt+S", "ctrl+alt+S"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 83, 6, "", 0, 0, False, "ctrl+alt+S", "ctrl+alt+S")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "94",
            _steps(
                _step(1, _ev_key(1, 84, 6, "", 0, 0, False, "ctrl+alt+T", "ctrl+alt+T"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 84, 6, "", 0, 0, False, "ctrl+alt+T", "ctrl+alt+T")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "95",
            _steps(
                _step(1, _ev_key(1, 85, 6, "", 0, 0, False, "ctrl+alt+U", "ctrl+alt+U"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 85, 6, "", 0, 0, False, "ctrl+alt+U", "ctrl+alt+U")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "96",
            _steps(
                _step(1, _ev_key(1, 86, 6, "", 0, 0, False, "ctrl+alt+V", "ctrl+alt+V"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 86, 6, "", 0, 0, False, "ctrl+alt+V", "ctrl+alt+V")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "97",
            _steps(
                _step(1, _ev_key(1, 87, 6, "", 0, 0, False, "ctrl+alt+W", "ctrl+alt+W"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 87, 6, "", 0, 0, False, "ctrl+alt+W", "ctrl+alt+W")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "98",
            _steps(_step(1, _ev_unk(0, "98"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "98"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "99",
            _steps(
                _step(1, _ev_key(1, 89, 6, "", 0, 0, False, "ctrl+alt+Y", "ctrl+alt+Y"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 89, 6, "", 0, 0, False, "ctrl+alt+Y", "ctrl+alt+Y")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "9a",
            _steps(
                _step(1, _ev_key(1, 90, 6, "", 0, 0, False, "ctrl+alt+Z", "ctrl+alt+Z"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 90, 6, "", 0, 0, False, "ctrl+alt+Z", "ctrl+alt+Z")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "9b",
            _steps(_step(1, _ev_unk(0, "9b"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "9b"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "9c",
            _steps(
                _step(
                    1, _ev_key(1, 92, 6, "", 0, 0, False, "ctrl+alt+\\", "ctrl+alt+\\")
                )
            ),
            _scan(
                1,
                _evlist(
                    _ev_key(1, 92, 6, "", 0, 0, False, "ctrl+alt+\\", "ctrl+alt+\\")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "9d",
            _steps(_step(1, _ev_unk(0, "9d"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "9d"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "9e",
            _steps(_step(1, _ev_unk(0, "9e"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "9e"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "9f",
            _steps(_step(1, _ev_unk(0, "9f"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "9f"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a0",
            _steps(_step(1, _ev_unk(0, "c2a0"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a0"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a1",
            _steps(_step(1, _ev_unk(0, "c2a1"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a1"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a2",
            _steps(_step(1, _ev_unk(0, "c2a2"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a2"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a3",
            _steps(_step(1, _ev_unk(0, "c2a3"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a3"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a4",
            _steps(_step(1, _ev_unk(0, "c2a4"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a4"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a5",
            _steps(_step(1, _ev_unk(0, "c2a5"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a5"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a6",
            _steps(_step(1, _ev_unk(0, "c2a6"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a6"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a7",
            _steps(_step(1, _ev_unk(0, "c2a7"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a7"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a8",
            _steps(_step(1, _ev_unk(0, "c2a8"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a8"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "a9",
            _steps(_step(1, _ev_unk(0, "c2a9"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2a9"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "aa",
            _steps(_step(1, _ev_unk(0, "c2aa"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2aa"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ab",
            _steps(_step(1, _ev_unk(0, "c2ab"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2ab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ac",
            _steps(_step(1, _ev_unk(0, "c2ac"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2ac"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ad",
            _steps(_step(1, _ev_unk(0, "c2ad"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2ad"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ae",
            _steps(_step(1, _ev_unk(0, "c2ae"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2ae"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "af",
            _steps(_step(1, _ev_unk(0, "c2af"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2af"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b0",
            _steps(_step(1, _ev_unk(0, "c2b0"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b0"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b1",
            _steps(_step(1, _ev_unk(0, "c2b1"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b1"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b2",
            _steps(_step(1, _ev_unk(0, "c2b2"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b2"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b3",
            _steps(_step(1, _ev_unk(0, "c2b3"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b3"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b4",
            _steps(_step(1, _ev_unk(0, "c2b4"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b4"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b5",
            _steps(_step(1, _ev_unk(0, "c2b5"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b5"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b6",
            _steps(_step(1, _ev_unk(0, "c2b6"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b6"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b7",
            _steps(_step(1, _ev_unk(0, "c2b7"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b7"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b8",
            _steps(_step(1, _ev_unk(0, "c2b8"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b8"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "b9",
            _steps(_step(1, _ev_unk(0, "c2b9"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2b9"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ba",
            _steps(_step(1, _ev_unk(0, "c2ba"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2ba"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "bb",
            _steps(_step(1, _ev_unk(0, "c2bb"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2bb"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "bc",
            _steps(_step(1, _ev_unk(0, "c2bc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2bc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "bd",
            _steps(_step(1, _ev_unk(0, "c2bd"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2bd"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "be",
            _steps(_step(1, _ev_unk(0, "c2be"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2be"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "bf",
            _steps(_step(1, _ev_unk(0, "c2bf"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c2bf"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c0",
            _steps(_step(1, _ev_unk(0, "c380"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c380"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c1",
            _steps(_step(1, _ev_unk(0, "c381"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c381"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c2",
            _steps(_step(1, _ev_unk(0, "c382"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c382"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c3",
            _steps(_step(1, _ev_unk(0, "c383"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c383"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c4",
            _steps(_step(1, _ev_unk(0, "c384"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c384"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c5",
            _steps(_step(1, _ev_unk(0, "c385"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c385"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c6",
            _steps(_step(1, _ev_unk(0, "c386"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c386"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c7",
            _steps(_step(1, _ev_unk(0, "c387"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c387"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c8",
            _steps(_step(1, _ev_unk(0, "c388"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c388"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c9",
            _steps(_step(1, _ev_unk(0, "c389"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c389"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ca",
            _steps(_step(1, _ev_unk(0, "c38a"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c38a"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "cb",
            _steps(_step(1, _ev_unk(0, "c38b"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c38b"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "cc",
            _steps(_step(1, _ev_unk(0, "c38c"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c38c"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "cd",
            _steps(_step(1, _ev_unk(0, "c38d"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c38d"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ce",
            _steps(_step(1, _ev_unk(0, "c38e"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c38e"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "cf",
            _steps(_step(1, _ev_unk(0, "c38f"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c38f"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d0",
            _steps(_step(1, _ev_unk(0, "c390"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c390"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d1",
            _steps(_step(1, _ev_unk(0, "c391"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c391"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d2",
            _steps(_step(1, _ev_unk(0, "c392"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c392"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d3",
            _steps(_step(1, _ev_unk(0, "c393"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c393"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d4",
            _steps(_step(1, _ev_unk(0, "c394"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c394"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d5",
            _steps(_step(1, _ev_unk(0, "c395"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c395"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d6",
            _steps(_step(1, _ev_unk(0, "c396"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c396"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d7",
            _steps(_step(1, _ev_unk(0, "c397"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c397"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d8",
            _steps(_step(1, _ev_unk(0, "c398"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c398"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "d9",
            _steps(_step(1, _ev_unk(0, "c399"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c399"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "da",
            _steps(_step(1, _ev_unk(0, "c39a"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c39a"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "db",
            _steps(_step(1, _ev_unk(0, "c39b"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c39b"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "dc",
            _steps(_step(1, _ev_unk(0, "c39c"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c39c"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "dd",
            _steps(_step(1, _ev_unk(0, "c39d"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c39d"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "de",
            _steps(_step(1, _ev_unk(0, "c39e"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c39e"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "df",
            _steps(_step(1, _ev_unk(0, "c39f"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c39f"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e0",
            _steps(_step(1, _ev_unk(0, "c3a0"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a0"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e1",
            _steps(_step(1, _ev_unk(0, "c3a1"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a1"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e2",
            _steps(_step(1, _ev_unk(0, "c3a2"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a2"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e3",
            _steps(_step(1, _ev_unk(0, "c3a3"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a3"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e4",
            _steps(_step(1, _ev_unk(0, "c3a4"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a4"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e5",
            _steps(_step(1, _ev_unk(0, "c3a5"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a5"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e6",
            _steps(_step(1, _ev_unk(0, "c3a6"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a6"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e7",
            _steps(_step(1, _ev_unk(0, "c3a7"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a7"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e8",
            _steps(_step(1, _ev_unk(0, "c3a8"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a8"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e9",
            _steps(_step(1, _ev_unk(0, "c3a9"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3a9"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ea",
            _steps(_step(1, _ev_unk(0, "c3aa"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3aa"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "eb",
            _steps(_step(1, _ev_unk(0, "c3ab"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3ab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ec",
            _steps(_step(1, _ev_unk(0, "c3ac"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3ac"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ed",
            _steps(_step(1, _ev_unk(0, "c3ad"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3ad"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ee",
            _steps(_step(1, _ev_unk(0, "c3ae"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3ae"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ef",
            _steps(_step(1, _ev_unk(0, "c3af"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3af"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f0",
            _steps(_step(1, _ev_unk(0, "c3b0"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b0"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f1",
            _steps(_step(1, _ev_unk(0, "c3b1"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b1"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f2",
            _steps(_step(1, _ev_unk(0, "c3b2"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b2"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f3",
            _steps(_step(1, _ev_unk(0, "c3b3"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b3"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f4",
            _steps(_step(1, _ev_unk(0, "c3b4"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b4"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f5",
            _steps(_step(1, _ev_unk(0, "c3b5"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b5"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f6",
            _steps(_step(1, _ev_unk(0, "c3b6"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b6"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f7",
            _steps(_step(1, _ev_unk(0, "c3b7"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b7"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f8",
            _steps(_step(1, _ev_unk(0, "c3b8"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b8"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f9",
            _steps(_step(1, _ev_unk(0, "c3b9"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3b9"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "fa",
            _steps(_step(1, _ev_unk(0, "c3ba"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3ba"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "fb",
            _steps(_step(1, _ev_unk(0, "c3bb"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3bb"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "fc",
            _steps(_step(1, _ev_unk(0, "c3bc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3bc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "fd",
            _steps(_step(1, _ev_unk(0, "c3bd"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3bd"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "fe",
            _steps(_step(1, _ev_unk(0, "c3be"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3be"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ff",
            _steps(_step(1, _ev_unk(0, "c3bf"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c3bf"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b80",
            _steps(
                _step(2, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b81",
            _steps(
                _step(2, _ev_key(1, 65, 6, "", 0, 0, False, "ctrl+alt+A", "ctrl+alt+A"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 65, 6, "", 0, 0, False, "ctrl+alt+A", "ctrl+alt+A")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b82",
            _steps(
                _step(2, _ev_key(1, 66, 6, "", 0, 0, False, "ctrl+alt+B", "ctrl+alt+B"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 66, 6, "", 0, 0, False, "ctrl+alt+B", "ctrl+alt+B")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b83",
            _steps(
                _step(2, _ev_key(1, 67, 6, "", 0, 0, False, "ctrl+alt+C", "ctrl+alt+C"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 67, 6, "", 0, 0, False, "ctrl+alt+C", "ctrl+alt+C")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b84",
            _steps(
                _step(2, _ev_key(1, 68, 6, "", 0, 0, False, "ctrl+alt+D", "ctrl+alt+D"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 68, 6, "", 0, 0, False, "ctrl+alt+D", "ctrl+alt+D")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b85",
            _steps(
                _step(2, _ev_key(1, 69, 6, "", 0, 0, False, "ctrl+alt+E", "ctrl+alt+E"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 69, 6, "", 0, 0, False, "ctrl+alt+E", "ctrl+alt+E")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b86",
            _steps(
                _step(2, _ev_key(1, 70, 6, "", 0, 0, False, "ctrl+alt+F", "ctrl+alt+F"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 70, 6, "", 0, 0, False, "ctrl+alt+F", "ctrl+alt+F")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b87",
            _steps(
                _step(2, _ev_key(1, 71, 6, "", 0, 0, False, "ctrl+alt+G", "ctrl+alt+G"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 71, 6, "", 0, 0, False, "ctrl+alt+G", "ctrl+alt+G")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b88",
            _steps(
                _step(2, _ev_key(1, 72, 6, "", 0, 0, False, "ctrl+alt+H", "ctrl+alt+H"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 72, 6, "", 0, 0, False, "ctrl+alt+H", "ctrl+alt+H")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b89",
            _steps(
                _step(2, _ev_key(1, 73, 6, "", 0, 0, False, "ctrl+alt+I", "ctrl+alt+I"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 73, 6, "", 0, 0, False, "ctrl+alt+I", "ctrl+alt+I")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b8a",
            _steps(
                _step(2, _ev_key(1, 74, 6, "", 0, 0, False, "ctrl+alt+J", "ctrl+alt+J"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 74, 6, "", 0, 0, False, "ctrl+alt+J", "ctrl+alt+J")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b8b",
            _steps(
                _step(2, _ev_key(1, 75, 6, "", 0, 0, False, "ctrl+alt+K", "ctrl+alt+K"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 75, 6, "", 0, 0, False, "ctrl+alt+K", "ctrl+alt+K")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b8c",
            _steps(
                _step(2, _ev_key(1, 76, 6, "", 0, 0, False, "ctrl+alt+L", "ctrl+alt+L"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 76, 6, "", 0, 0, False, "ctrl+alt+L", "ctrl+alt+L")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b8d",
            _steps(
                _step(2, _ev_key(1, 77, 6, "", 0, 0, False, "ctrl+alt+M", "ctrl+alt+M"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 77, 6, "", 0, 0, False, "ctrl+alt+M", "ctrl+alt+M")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b8e",
            _steps(
                _step(2, _ev_key(1, 78, 6, "", 0, 0, False, "ctrl+alt+N", "ctrl+alt+N"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 78, 6, "", 0, 0, False, "ctrl+alt+N", "ctrl+alt+N")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b8f",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "8f")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "8f")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b90",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "90")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "90")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b91",
            _steps(
                _step(2, _ev_key(1, 81, 6, "", 0, 0, False, "ctrl+alt+Q", "ctrl+alt+Q"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 81, 6, "", 0, 0, False, "ctrl+alt+Q", "ctrl+alt+Q")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b92",
            _steps(
                _step(2, _ev_key(1, 82, 6, "", 0, 0, False, "ctrl+alt+R", "ctrl+alt+R"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 82, 6, "", 0, 0, False, "ctrl+alt+R", "ctrl+alt+R")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b93",
            _steps(
                _step(2, _ev_key(1, 83, 6, "", 0, 0, False, "ctrl+alt+S", "ctrl+alt+S"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 83, 6, "", 0, 0, False, "ctrl+alt+S", "ctrl+alt+S")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b94",
            _steps(
                _step(2, _ev_key(1, 84, 6, "", 0, 0, False, "ctrl+alt+T", "ctrl+alt+T"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 84, 6, "", 0, 0, False, "ctrl+alt+T", "ctrl+alt+T")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b95",
            _steps(
                _step(2, _ev_key(1, 85, 6, "", 0, 0, False, "ctrl+alt+U", "ctrl+alt+U"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 85, 6, "", 0, 0, False, "ctrl+alt+U", "ctrl+alt+U")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b96",
            _steps(
                _step(2, _ev_key(1, 86, 6, "", 0, 0, False, "ctrl+alt+V", "ctrl+alt+V"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 86, 6, "", 0, 0, False, "ctrl+alt+V", "ctrl+alt+V")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b97",
            _steps(
                _step(2, _ev_key(1, 87, 6, "", 0, 0, False, "ctrl+alt+W", "ctrl+alt+W"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 87, 6, "", 0, 0, False, "ctrl+alt+W", "ctrl+alt+W")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b98",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "98")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "98")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b99",
            _steps(
                _step(2, _ev_key(1, 89, 6, "", 0, 0, False, "ctrl+alt+Y", "ctrl+alt+Y"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 89, 6, "", 0, 0, False, "ctrl+alt+Y", "ctrl+alt+Y")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b9a",
            _steps(
                _step(2, _ev_key(1, 90, 6, "", 0, 0, False, "ctrl+alt+Z", "ctrl+alt+Z"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 90, 6, "", 0, 0, False, "ctrl+alt+Z", "ctrl+alt+Z")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b9b",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "9b")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "9b")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b9c",
            _steps(
                _step(
                    2, _ev_key(1, 92, 6, "", 0, 0, False, "ctrl+alt+\\", "ctrl+alt+\\")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 92, 6, "", 0, 0, False, "ctrl+alt+\\", "ctrl+alt+\\")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b9d",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "9d")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "9d")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b9e",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "9e")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "9e")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b9f",
            _steps(
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                _step(1, _ev_unk(0, "9f")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"), _ev_unk(0, "9f")
                ),
            ),
            True,
            True,
        )
    )
    return cases^


def w13_utf8_cases() raises -> List[W13Case]:
    """decode/utf8.json: UTF-8 runes, grapheme clusters, truncated and invalid input."""
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "c3a9",
            _steps(
                _step(2, _ev_key(1, 233, 0, "\u00e9", 0, 0, False, "\u00e9", "\u00e9"))
            ),
            _scan(
                2,
                _evlist(_ev_key(1, 233, 0, "\u00e9", 0, 0, False, "\u00e9", "\u00e9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "65cc81",
            _steps(
                _step(1, _ev_key(1, 101, 0, "e", 0, 0, False, "e", "e")),
                _step(2, _ev_key(1, 769, 0, "\u0301", 0, 0, False, "\u0301", "\u0301")),
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 101, 0, "e", 0, 0, False, "e", "e"),
                    _ev_key(1, 769, 0, "\u0301", 0, 0, False, "\u0301", "\u0301"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e29883",
            _steps(
                _step(3, _ev_key(1, 9731, 0, "\u2603", 0, 0, False, "\u2603", "\u2603"))
            ),
            _scan(
                3,
                _evlist(_ev_key(1, 9731, 0, "\u2603", 0, 0, False, "\u2603", "\u2603")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e697a5e69cac",
            _steps(
                _step(
                    3, _ev_key(1, 26085, 0, "\u65e5", 0, 0, False, "\u65e5", "\u65e5")
                ),
                _step(
                    3, _ev_key(1, 26412, 0, "\u672c", 0, 0, False, "\u672c", "\u672c")
                ),
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 26085, 0, "\u65e5", 0, 0, False, "\u65e5", "\u65e5"),
                    _ev_key(1, 26412, 0, "\u672c", 0, 0, False, "\u672c", "\u672c"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f09f9880",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        128512,
                        0,
                        "\U0001f600",
                        0,
                        0,
                        False,
                        "\U0001f600",
                        "\U0001f600",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        128512,
                        0,
                        "\U0001f600",
                        0,
                        0,
                        False,
                        "\U0001f600",
                        "\U0001f600",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f09f918df09f8fbd",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f44d\U0001f3fd",
                        0,
                        0,
                        False,
                        "\U0001f44d\U0001f3fd",
                        "\U0001f44d\U0001f3fd",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f44d\U0001f3fd",
                        0,
                        0,
                        False,
                        "\U0001f44d\U0001f3fd",
                        "\U0001f44d\U0001f3fd",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f09f91a8e2808df09f91a9e2808df09f91a7",
            _steps(
                _step(
                    18,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f468\u200d\U0001f469\u200d\U0001f467",
                        0,
                        0,
                        False,
                        "\U0001f468\u200d\U0001f469\u200d\U0001f467",
                        "\U0001f468\u200d\U0001f469\u200d\U0001f467",
                    ),
                )
            ),
            _scan(
                18,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f468\u200d\U0001f469\u200d\U0001f467",
                        0,
                        0,
                        False,
                        "\U0001f468\u200d\U0001f469\u200d\U0001f467",
                        "\U0001f468\u200d\U0001f469\u200d\U0001f467",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f09f87aff09f87b5",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f1ef\U0001f1f5",
                        0,
                        0,
                        False,
                        "\U0001f1ef\U0001f1f5",
                        "\U0001f1ef\U0001f1f5",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f1ef\U0001f1f5",
                        0,
                        0,
                        False,
                        "\U0001f1ef\U0001f1f5",
                        "\U0001f1ef\U0001f1f5",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f09f87aff09f87b5f09f87baf09f87b8",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f1ef\U0001f1f5",
                        0,
                        0,
                        False,
                        "\U0001f1ef\U0001f1f5",
                        "\U0001f1ef\U0001f1f5",
                    ),
                ),
                _step(
                    8,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f1fa\U0001f1f8",
                        0,
                        0,
                        False,
                        "\U0001f1fa\U0001f1f8",
                        "\U0001f1fa\U0001f1f8",
                    ),
                ),
            ),
            _scan(
                16,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f1ef\U0001f1f5",
                        0,
                        0,
                        False,
                        "\U0001f1ef\U0001f1f5",
                        "\U0001f1ef\U0001f1f5",
                    ),
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\U0001f1fa\U0001f1f8",
                        0,
                        0,
                        False,
                        "\U0001f1fa\U0001f1f8",
                        "\U0001f1fa\U0001f1f8",
                    ),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e29da4efb88f",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\u2764\ufe0f",
                        0,
                        0,
                        False,
                        "\u2764\ufe0f",
                        "\u2764\ufe0f",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\u2764\ufe0f",
                        0,
                        0,
                        False,
                        "\u2764\ufe0f",
                        "\u2764\ufe0f",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "61e2808d62",
            _steps(
                _step(1, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a")),
                _step(
                    3, _ev_key(1, 8205, 0, "\u200d", 0, 0, False, "\u200d", "\u200d")
                ),
                _step(1, _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b")),
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"),
                    _ev_key(1, 8205, 0, "\u200d", 0, 0, False, "\u200d", "\u200d"),
                    _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e2808b",
            _steps(
                _step(3, _ev_key(1, 8203, 0, "\u200b", 0, 0, False, "\u200b", "\u200b"))
            ),
            _scan(
                3,
                _evlist(_ev_key(1, 8203, 0, "\u200b", 0, 0, False, "\u200b", "\u200b")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e0b881e0b8b1",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\u0e01\u0e31",
                        0,
                        0,
                        False,
                        "\u0e01\u0e31",
                        "\u0e01\u0e31",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\u0e01\u0e31",
                        0,
                        0,
                        False,
                        "\u0e01\u0e31",
                        "\u0e01\u0e31",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "ed959c",
            _steps(
                _step(
                    3, _ev_key(1, 54620, 0, "\ud55c", 0, 0, False, "\ud55c", "\ud55c")
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 54620, 0, "\ud55c", 0, 0, False, "\ud55c", "\ud55c")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e18480e185a1e186a8",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\u1100\u1161\u11a8",
                        0,
                        0,
                        False,
                        "\u1100\u1161\u11a8",
                        "\u1100\u1161\u11a8",
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1,
                        1114112,
                        0,
                        "\u1100\u1161\u11a8",
                        0,
                        0,
                        False,
                        "\u1100\u1161\u11a8",
                        "\u1100\u1161\u11a8",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "cea9",
            _steps(
                _step(2, _ev_key(1, 937, 0, "\u03a9", 0, 0, False, "\u03a9", "\u03a9"))
            ),
            _scan(
                2,
                _evlist(_ev_key(1, 937, 0, "\u03a9", 0, 0, False, "\u03a9", "\u03a9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "efbbbf",
            _steps(
                _step(
                    3, _ev_key(1, 65279, 0, "\ufeff", 0, 0, False, "\ufeff", "\ufeff")
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 65279, 0, "\ufeff", 0, 0, False, "\ufeff", "\ufeff")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f48fbfbf",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114111,
                        0,
                        "\U0010ffff",
                        0,
                        0,
                        False,
                        "\U0010ffff",
                        "\U0010ffff",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114111,
                        0,
                        "\U0010ffff",
                        0,
                        0,
                        False,
                        "\U0010ffff",
                        "\U0010ffff",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c3",
            _steps(_step(1, _ev_unk(0, "c383"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_unk(0, "c383"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "e298",
            _steps(_step(1, _ev_unk(0, "c3a2")), _step(1, _ev_unk(0, "98"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_unk(0, "c3a2"), _ev_unk(0, "98"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f09f98",
            _steps(_step(1, _ev_unk(0, "c3b0")), _step(2, _ev_unk(0, "9f98"))),
            _scan(0, _evlist()),
            _scan(3, _evlist(_ev_unk(0, "c3b0"), _ev_unk(0, "9f98"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c328",
            _steps(
                _step(1, _ev_unk(0, "c383")),
                _step(1, _ev_key(1, 40, 0, "(", 0, 0, False, "(", "(")),
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_unk(0, "c383"), _ev_key(1, 40, 0, "(", 0, 0, False, "(", "(")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "eda080",
            _steps(
                _step(1, _ev_unk(0, "c3ad")),
                _step(1, _ev_unk(0, "c2a0")),
                _step(
                    1, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")
                ),
            ),
            _scan(0, _evlist()),
            _scan(
                3,
                _evlist(
                    _ev_unk(0, "c3ad"),
                    _ev_unk(0, "c2a0"),
                    _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"),
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "f4908080",
            _steps(
                _step(1, _ev_unk(0, "c3b4")),
                _step(1, _ev_unk(0, "90")),
                _step(
                    1, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")
                ),
                _step(
                    1, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")
                ),
            ),
            _scan(0, _evlist()),
            _scan(
                4,
                _evlist(
                    _ev_unk(0, "c3b4"),
                    _ev_unk(0, "90"),
                    _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"),
                    _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"),
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "c0af",
            _steps(_step(1, _ev_unk(0, "c380")), _step(1, _ev_unk(0, "c2af"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_unk(0, "c380"), _ev_unk(0, "c2af"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "61ff62",
            _steps(
                _step(1, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a")),
                _step(1, _ev_unk(0, "c3bf")),
                _step(1, _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b")),
            ),
            _scan(1, _evlist(_ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"))),
            _scan(
                2,
                _evlist(
                    _ev_unk(0, "c3bf"), _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "616263",
            _steps(
                _step(1, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a")),
                _step(1, _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b")),
                _step(1, _ev_key(1, 99, 0, "c", 0, 0, False, "c", "c")),
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"),
                    _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b"),
                    _ev_key(1, 99, 0, "c", 0, 0, False, "c", "c"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "48656c6c6f2c20e4b896e7958c",
            _steps(
                _step(1, _ev_key(1, 104, 1, "H", 72, 0, False, "H", "shift+h")),
                _step(1, _ev_key(1, 101, 0, "e", 0, 0, False, "e", "e")),
                _step(1, _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l")),
                _step(1, _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l")),
                _step(1, _ev_key(1, 111, 0, "o", 0, 0, False, "o", "o")),
                _step(1, _ev_key(1, 44, 0, ",", 0, 0, False, ",", ",")),
                _step(1, _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space")),
                _step(
                    3, _ev_key(1, 19990, 0, "\u4e16", 0, 0, False, "\u4e16", "\u4e16")
                ),
                _step(
                    3, _ev_key(1, 30028, 0, "\u754c", 0, 0, False, "\u754c", "\u754c")
                ),
            ),
            _scan(
                13,
                _evlist(
                    _ev_key(1, 104, 1, "H", 72, 0, False, "H", "shift+h"),
                    _ev_key(1, 101, 0, "e", 0, 0, False, "e", "e"),
                    _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l"),
                    _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l"),
                    _ev_key(1, 111, 0, "o", 0, 0, False, "o", "o"),
                    _ev_key(1, 44, 0, ",", 0, 0, False, ",", ","),
                    _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"),
                    _ev_key(1, 19990, 0, "\u4e16", 0, 0, False, "\u4e16", "\u4e16"),
                    _ev_key(1, 30028, 0, "\u754c", 0, 0, False, "\u754c", "\u754c"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1bf09f9880",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        128512,
                        2,
                        "",
                        0,
                        0,
                        False,
                        "alt+\U0001f600",
                        "alt+\U0001f600",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        128512,
                        2,
                        "",
                        0,
                        0,
                        False,
                        "alt+\U0001f600",
                        "alt+\U0001f600",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1bc3a9",
            _steps(
                _step(
                    3, _ev_key(1, 233, 2, "", 0, 0, False, "alt+\u00e9", "alt+\u00e9")
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 233, 2, "", 0, 0, False, "alt+\u00e9", "alt+\u00e9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_csi_letter_cases() raises -> List[W13Case]:
    """decode/csi_letter_keys.json: CSI letter keys with xterm modifiers and the F3/CPR ambiguity.
    """
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "1b5b41",
            _steps(_step(3, _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(3, _evlist(_ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3141",
            _steps(_step(6, _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(6, _evlist(_ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3241",
            _steps(
                _step(
                    6, _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3341",
            _steps(
                _step(6, _ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(
                6, _evlist(_ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3441",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 3, "", 0, 0, False, "alt+shift+up", "alt+shift+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 3, "", 0, 0, False, "alt+shift+up", "alt+shift+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3541",
            _steps(
                _step(6, _ev_key(1, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3641",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 5, "", 0, 0, False, "ctrl+shift+up", "ctrl+shift+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 5, "", 0, 0, False, "ctrl+shift+up", "ctrl+shift+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3741",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 6, "", 0, 0, False, "ctrl+alt+up", "ctrl+alt+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 6, "", 0, 0, False, "ctrl+alt+up", "ctrl+alt+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3841",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114113,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+up",
                        "ctrl+alt+shift+up",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+up",
                        "ctrl+alt+shift+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3941",
            _steps(
                _step(6, _ev_key(1, 1114113, 8, "", 0, 0, False, "meta+up", "meta+up"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114113, 8, "", 0, 0, False, "meta+up", "meta+up")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313041",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114113, 9, "", 0, 0, False, "shift+meta+up", "shift+meta+up"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114113, 9, "", 0, 0, False, "shift+meta+up", "shift+meta+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313141",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114113, 10, "", 0, 0, False, "alt+meta+up", "alt+meta+up"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114113, 10, "", 0, 0, False, "alt+meta+up", "alt+meta+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313241",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+up",
                        "alt+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+up",
                        "alt+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313341",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114113, 12, "", 0, 0, False, "ctrl+meta+up", "ctrl+meta+up"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114113, 12, "", 0, 0, False, "ctrl+meta+up", "ctrl+meta+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313441",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+up",
                        "ctrl+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+up",
                        "ctrl+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313541",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+up",
                        "ctrl+alt+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+up",
                        "ctrl+alt+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313641",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+up",
                        "ctrl+alt+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+up",
                        "ctrl+alt+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3541",
            _steps(_step(4, _ev_unk(1, "1b5b3541"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3541"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363541",
            _steps(_step(7, _ev_key(1, 1114113, 64, "", 0, 0, False, "up", "up"))),
            _scan(7, _evlist(_ev_key(1, 1114113, 64, "", 0, 0, False, "up", "up"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323941",
            _steps(_step(8, _ev_key(1, 1114113, 128, "", 0, 0, False, "up", "up"))),
            _scan(8, _evlist(_ev_key(1, 1114113, 128, "", 0, 0, False, "up", "up"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b42",
            _steps(_step(3, _ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"))),
            _scan(3, _evlist(_ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3142",
            _steps(_step(6, _ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"))),
            _scan(6, _evlist(_ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3242",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3342",
            _steps(
                _step(
                    6, _ev_key(1, 1114114, 2, "", 0, 0, False, "alt+down", "alt+down")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114114, 2, "", 0, 0, False, "alt+down", "alt+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3442",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+down",
                        "alt+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+down",
                        "alt+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3542",
            _steps(
                _step(
                    6, _ev_key(1, 1114114, 4, "", 0, 0, False, "ctrl+down", "ctrl+down")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114114, 4, "", 0, 0, False, "ctrl+down", "ctrl+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3642",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+down",
                        "ctrl+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+down",
                        "ctrl+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3742",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114114, 6, "", 0, 0, False, "ctrl+alt+down", "ctrl+alt+down"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114114, 6, "", 0, 0, False, "ctrl+alt+down", "ctrl+alt+down"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3842",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+down",
                        "ctrl+alt+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+down",
                        "ctrl+alt+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3942",
            _steps(
                _step(
                    6, _ev_key(1, 1114114, 8, "", 0, 0, False, "meta+down", "meta+down")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114114, 8, "", 0, 0, False, "meta+down", "meta+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313042",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+down",
                        "shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+down",
                        "shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313142",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+down",
                        "alt+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+down",
                        "alt+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313242",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+down",
                        "alt+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+down",
                        "alt+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313342",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+down",
                        "ctrl+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+down",
                        "ctrl+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313442",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+down",
                        "ctrl+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+down",
                        "ctrl+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313542",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+down",
                        "ctrl+alt+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+down",
                        "ctrl+alt+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313642",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+down",
                        "ctrl+alt+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+down",
                        "ctrl+alt+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3542",
            _steps(_step(4, _ev_unk(1, "1b5b3542"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3542"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363542",
            _steps(_step(7, _ev_key(1, 1114114, 64, "", 0, 0, False, "down", "down"))),
            _scan(7, _evlist(_ev_key(1, 1114114, 64, "", 0, 0, False, "down", "down"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323942",
            _steps(_step(8, _ev_key(1, 1114114, 128, "", 0, 0, False, "down", "down"))),
            _scan(
                8, _evlist(_ev_key(1, 1114114, 128, "", 0, 0, False, "down", "down"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b43",
            _steps(_step(3, _ev_key(1, 1114115, 0, "", 0, 0, False, "right", "right"))),
            _scan(
                3, _evlist(_ev_key(1, 1114115, 0, "", 0, 0, False, "right", "right"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3143",
            _steps(_step(6, _ev_key(1, 1114115, 0, "", 0, 0, False, "right", "right"))),
            _scan(
                6, _evlist(_ev_key(1, 1114115, 0, "", 0, 0, False, "right", "right"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3243",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3343",
            _steps(
                _step(
                    6, _ev_key(1, 1114115, 2, "", 0, 0, False, "alt+right", "alt+right")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114115, 2, "", 0, 0, False, "alt+right", "alt+right")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3443",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+right",
                        "alt+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+right",
                        "alt+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3543",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114115, 4, "", 0, 0, False, "ctrl+right", "ctrl+right"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114115, 4, "", 0, 0, False, "ctrl+right", "ctrl+right")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3643",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+right",
                        "ctrl+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+right",
                        "ctrl+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3743",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        6,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+right",
                        "ctrl+alt+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        6,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+right",
                        "ctrl+alt+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3843",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+right",
                        "ctrl+alt+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+right",
                        "ctrl+alt+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3943",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114115, 8, "", 0, 0, False, "meta+right", "meta+right"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114115, 8, "", 0, 0, False, "meta+right", "meta+right")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313043",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+right",
                        "shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+right",
                        "shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313143",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+right",
                        "alt+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+right",
                        "alt+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313243",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+right",
                        "alt+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+right",
                        "alt+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313343",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+right",
                        "ctrl+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+right",
                        "ctrl+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313443",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+right",
                        "ctrl+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+right",
                        "ctrl+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313543",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+right",
                        "ctrl+alt+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+right",
                        "ctrl+alt+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313643",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+right",
                        "ctrl+alt+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+right",
                        "ctrl+alt+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3543",
            _steps(_step(4, _ev_unk(1, "1b5b3543"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3543"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363543",
            _steps(
                _step(7, _ev_key(1, 1114115, 64, "", 0, 0, False, "right", "right"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114115, 64, "", 0, 0, False, "right", "right"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323943",
            _steps(
                _step(8, _ev_key(1, 1114115, 128, "", 0, 0, False, "right", "right"))
            ),
            _scan(
                8, _evlist(_ev_key(1, 1114115, 128, "", 0, 0, False, "right", "right"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b44",
            _steps(_step(3, _ev_key(1, 1114116, 0, "", 0, 0, False, "left", "left"))),
            _scan(3, _evlist(_ev_key(1, 1114116, 0, "", 0, 0, False, "left", "left"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3144",
            _steps(_step(6, _ev_key(1, 1114116, 0, "", 0, 0, False, "left", "left"))),
            _scan(6, _evlist(_ev_key(1, 1114116, 0, "", 0, 0, False, "left", "left"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3244",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3344",
            _steps(
                _step(
                    6, _ev_key(1, 1114116, 2, "", 0, 0, False, "alt+left", "alt+left")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114116, 2, "", 0, 0, False, "alt+left", "alt+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3444",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+left",
                        "alt+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+left",
                        "alt+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3544",
            _steps(
                _step(
                    6, _ev_key(1, 1114116, 4, "", 0, 0, False, "ctrl+left", "ctrl+left")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114116, 4, "", 0, 0, False, "ctrl+left", "ctrl+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3644",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+left",
                        "ctrl+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+left",
                        "ctrl+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3744",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114116, 6, "", 0, 0, False, "ctrl+alt+left", "ctrl+alt+left"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114116, 6, "", 0, 0, False, "ctrl+alt+left", "ctrl+alt+left"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3844",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+left",
                        "ctrl+alt+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+left",
                        "ctrl+alt+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3944",
            _steps(
                _step(
                    6, _ev_key(1, 1114116, 8, "", 0, 0, False, "meta+left", "meta+left")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114116, 8, "", 0, 0, False, "meta+left", "meta+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313044",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+left",
                        "shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+left",
                        "shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313144",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+left",
                        "alt+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+left",
                        "alt+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313244",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+left",
                        "alt+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+left",
                        "alt+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313344",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+left",
                        "ctrl+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+left",
                        "ctrl+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313444",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+left",
                        "ctrl+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+left",
                        "ctrl+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313544",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+left",
                        "ctrl+alt+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+left",
                        "ctrl+alt+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313644",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+left",
                        "ctrl+alt+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+left",
                        "ctrl+alt+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3544",
            _steps(_step(4, _ev_unk(1, "1b5b3544"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3544"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363544",
            _steps(_step(7, _ev_key(1, 1114116, 64, "", 0, 0, False, "left", "left"))),
            _scan(7, _evlist(_ev_key(1, 1114116, 64, "", 0, 0, False, "left", "left"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323944",
            _steps(_step(8, _ev_key(1, 1114116, 128, "", 0, 0, False, "left", "left"))),
            _scan(
                8, _evlist(_ev_key(1, 1114116, 128, "", 0, 0, False, "left", "left"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b45",
            _steps(_step(3, _ev_key(1, 1114117, 0, "", 0, 0, False, "begin", "begin"))),
            _scan(
                3, _evlist(_ev_key(1, 1114117, 0, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3145",
            _steps(_step(6, _ev_key(1, 1114117, 0, "", 0, 0, False, "begin", "begin"))),
            _scan(
                6, _evlist(_ev_key(1, 1114117, 0, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3245",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114117, 1, "", 0, 0, False, "shift+begin", "shift+begin"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114117, 1, "", 0, 0, False, "shift+begin", "shift+begin"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3345",
            _steps(
                _step(
                    6, _ev_key(1, 1114117, 2, "", 0, 0, False, "alt+begin", "alt+begin")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114117, 2, "", 0, 0, False, "alt+begin", "alt+begin")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3445",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114117,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+begin",
                        "alt+shift+begin",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+begin",
                        "alt+shift+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3545",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114117, 4, "", 0, 0, False, "ctrl+begin", "ctrl+begin"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114117, 4, "", 0, 0, False, "ctrl+begin", "ctrl+begin")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3645",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114117,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+begin",
                        "ctrl+shift+begin",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+begin",
                        "ctrl+shift+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3745",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114117,
                        6,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+begin",
                        "ctrl+alt+begin",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        6,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+begin",
                        "ctrl+alt+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3845",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114117,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+begin",
                        "ctrl+alt+shift+begin",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+begin",
                        "ctrl+alt+shift+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3945",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114117, 8, "", 0, 0, False, "meta+begin", "meta+begin"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114117, 8, "", 0, 0, False, "meta+begin", "meta+begin")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313045",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+begin",
                        "shift+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+begin",
                        "shift+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313145",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+begin",
                        "alt+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+begin",
                        "alt+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313245",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+begin",
                        "alt+shift+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+begin",
                        "alt+shift+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313345",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+begin",
                        "ctrl+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+begin",
                        "ctrl+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313445",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+begin",
                        "ctrl+shift+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+begin",
                        "ctrl+shift+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313545",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+begin",
                        "ctrl+alt+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+begin",
                        "ctrl+alt+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313645",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114117,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+begin",
                        "ctrl+alt+shift+meta+begin",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114117,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+begin",
                        "ctrl+alt+shift+meta+begin",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3545",
            _steps(_step(4, _ev_unk(1, "1b5b3545"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3545"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363545",
            _steps(
                _step(7, _ev_key(1, 1114117, 64, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114117, 64, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323945",
            _steps(
                _step(8, _ev_key(1, 1114117, 128, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(
                8, _evlist(_ev_key(1, 1114117, 128, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b46",
            _steps(_step(3, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(3, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3146",
            _steps(_step(6, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(6, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3246",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3346",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3446",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114125, 3, "", 0, 0, False, "alt+shift+end", "alt+shift+end"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114125, 3, "", 0, 0, False, "alt+shift+end", "alt+shift+end"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3546",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3646",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114125,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+end",
                        "ctrl+shift+end",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+end",
                        "ctrl+shift+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3746",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114125, 6, "", 0, 0, False, "ctrl+alt+end", "ctrl+alt+end"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114125, 6, "", 0, 0, False, "ctrl+alt+end", "ctrl+alt+end"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3846",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114125,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+end",
                        "ctrl+alt+shift+end",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+end",
                        "ctrl+alt+shift+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3946",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313046",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+end",
                        "shift+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+end",
                        "shift+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313146",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114125, 10, "", 0, 0, False, "alt+meta+end", "alt+meta+end"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114125, 10, "", 0, 0, False, "alt+meta+end", "alt+meta+end"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313246",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+end",
                        "alt+shift+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+end",
                        "alt+shift+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313346",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+end",
                        "ctrl+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+end",
                        "ctrl+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313446",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+end",
                        "ctrl+shift+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+end",
                        "ctrl+shift+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313546",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+end",
                        "ctrl+alt+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+end",
                        "ctrl+alt+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313646",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+end",
                        "ctrl+alt+shift+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+end",
                        "ctrl+alt+shift+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3546",
            _steps(_step(4, _ev_unk(1, "1b5b3546"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3546"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363546",
            _steps(_step(7, _ev_key(1, 1114125, 64, "", 0, 0, False, "end", "end"))),
            _scan(7, _evlist(_ev_key(1, 1114125, 64, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323946",
            _steps(_step(8, _ev_key(1, 1114125, 128, "", 0, 0, False, "end", "end"))),
            _scan(8, _evlist(_ev_key(1, 1114125, 128, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b48",
            _steps(_step(3, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(3, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3148",
            _steps(_step(6, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(6, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3248",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3348",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3448",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114124,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+home",
                        "alt+shift+home",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+home",
                        "alt+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3548",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3648",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114124,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+home",
                        "ctrl+shift+home",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+home",
                        "ctrl+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3748",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114124, 6, "", 0, 0, False, "ctrl+alt+home", "ctrl+alt+home"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114124, 6, "", 0, 0, False, "ctrl+alt+home", "ctrl+alt+home"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3848",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114124,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+home",
                        "ctrl+alt+shift+home",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+home",
                        "ctrl+alt+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3948",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313048",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+home",
                        "shift+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+home",
                        "shift+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313148",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+home",
                        "alt+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        10,
                        "",
                        0,
                        0,
                        False,
                        "alt+meta+home",
                        "alt+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313248",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+home",
                        "alt+shift+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+home",
                        "alt+shift+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313348",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+home",
                        "ctrl+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        12,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+meta+home",
                        "ctrl+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313448",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+home",
                        "ctrl+shift+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+home",
                        "ctrl+shift+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313548",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+home",
                        "ctrl+alt+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+home",
                        "ctrl+alt+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313648",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+home",
                        "ctrl+alt+shift+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+home",
                        "ctrl+alt+shift+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3548",
            _steps(_step(4, _ev_unk(1, "1b5b3548"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3548"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363548",
            _steps(_step(7, _ev_key(1, 1114124, 64, "", 0, 0, False, "home", "home"))),
            _scan(7, _evlist(_ev_key(1, 1114124, 64, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323948",
            _steps(_step(8, _ev_key(1, 1114124, 128, "", 0, 0, False, "home", "home"))),
            _scan(
                8, _evlist(_ev_key(1, 1114124, 128, "", 0, 0, False, "home", "home"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b50",
            _steps(_step(3, _ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(3, _evlist(_ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3150",
            _steps(_step(6, _ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(6, _evlist(_ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3350",
            _steps(
                _step(6, _ev_key(1, 1114156, 2, "", 0, 0, False, "alt+f1", "alt+f1"))
            ),
            _scan(
                6, _evlist(_ev_key(1, 1114156, 2, "", 0, 0, False, "alt+f1", "alt+f1"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3450",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114156, 3, "", 0, 0, False, "alt+shift+f1", "alt+shift+f1"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114156, 3, "", 0, 0, False, "alt+shift+f1", "alt+shift+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3650",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114156, 5, "", 0, 0, False, "ctrl+shift+f1", "ctrl+shift+f1"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114156, 5, "", 0, 0, False, "ctrl+shift+f1", "ctrl+shift+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3750",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114156, 6, "", 0, 0, False, "ctrl+alt+f1", "ctrl+alt+f1"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114156, 6, "", 0, 0, False, "ctrl+alt+f1", "ctrl+alt+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3850",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114156,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f1",
                        "ctrl+alt+shift+f1",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f1",
                        "ctrl+alt+shift+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3950",
            _steps(
                _step(6, _ev_key(1, 1114156, 8, "", 0, 0, False, "meta+f1", "meta+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 8, "", 0, 0, False, "meta+f1", "meta+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313050",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114156, 9, "", 0, 0, False, "shift+meta+f1", "shift+meta+f1"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114156, 9, "", 0, 0, False, "shift+meta+f1", "shift+meta+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313150",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114156, 10, "", 0, 0, False, "alt+meta+f1", "alt+meta+f1"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114156, 10, "", 0, 0, False, "alt+meta+f1", "alt+meta+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313250",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114156,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f1",
                        "alt+shift+meta+f1",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f1",
                        "alt+shift+meta+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313350",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114156, 12, "", 0, 0, False, "ctrl+meta+f1", "ctrl+meta+f1"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114156, 12, "", 0, 0, False, "ctrl+meta+f1", "ctrl+meta+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313450",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114156,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f1",
                        "ctrl+shift+meta+f1",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f1",
                        "ctrl+shift+meta+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313550",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114156,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f1",
                        "ctrl+alt+meta+f1",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f1",
                        "ctrl+alt+meta+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313650",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114156,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f1",
                        "ctrl+alt+shift+meta+f1",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f1",
                        "ctrl+alt+shift+meta+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3550",
            _steps(_step(4, _ev_unk(1, "1b5b3550"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3550"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363550",
            _steps(_step(7, _ev_key(1, 1114156, 64, "", 0, 0, False, "f1", "f1"))),
            _scan(7, _evlist(_ev_key(1, 1114156, 64, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323950",
            _steps(_step(8, _ev_key(1, 1114156, 128, "", 0, 0, False, "f1", "f1"))),
            _scan(8, _evlist(_ev_key(1, 1114156, 128, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b51",
            _steps(_step(3, _ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(3, _evlist(_ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3151",
            _steps(_step(6, _ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(6, _evlist(_ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3251",
            _steps(
                _step(
                    6, _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3351",
            _steps(
                _step(6, _ev_key(1, 1114157, 2, "", 0, 0, False, "alt+f2", "alt+f2"))
            ),
            _scan(
                6, _evlist(_ev_key(1, 1114157, 2, "", 0, 0, False, "alt+f2", "alt+f2"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3451",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114157, 3, "", 0, 0, False, "alt+shift+f2", "alt+shift+f2"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114157, 3, "", 0, 0, False, "alt+shift+f2", "alt+shift+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3551",
            _steps(
                _step(6, _ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3651",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114157, 5, "", 0, 0, False, "ctrl+shift+f2", "ctrl+shift+f2"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114157, 5, "", 0, 0, False, "ctrl+shift+f2", "ctrl+shift+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3751",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114157, 6, "", 0, 0, False, "ctrl+alt+f2", "ctrl+alt+f2"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114157, 6, "", 0, 0, False, "ctrl+alt+f2", "ctrl+alt+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3851",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114157,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f2",
                        "ctrl+alt+shift+f2",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f2",
                        "ctrl+alt+shift+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3951",
            _steps(
                _step(6, _ev_key(1, 1114157, 8, "", 0, 0, False, "meta+f2", "meta+f2"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114157, 8, "", 0, 0, False, "meta+f2", "meta+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313051",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114157, 9, "", 0, 0, False, "shift+meta+f2", "shift+meta+f2"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114157, 9, "", 0, 0, False, "shift+meta+f2", "shift+meta+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313151",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114157, 10, "", 0, 0, False, "alt+meta+f2", "alt+meta+f2"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114157, 10, "", 0, 0, False, "alt+meta+f2", "alt+meta+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313251",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114157,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f2",
                        "alt+shift+meta+f2",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f2",
                        "alt+shift+meta+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313351",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114157, 12, "", 0, 0, False, "ctrl+meta+f2", "ctrl+meta+f2"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114157, 12, "", 0, 0, False, "ctrl+meta+f2", "ctrl+meta+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313451",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114157,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f2",
                        "ctrl+shift+meta+f2",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f2",
                        "ctrl+shift+meta+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313551",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114157,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f2",
                        "ctrl+alt+meta+f2",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f2",
                        "ctrl+alt+meta+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313651",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114157,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f2",
                        "ctrl+alt+shift+meta+f2",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f2",
                        "ctrl+alt+shift+meta+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3551",
            _steps(_step(4, _ev_unk(1, "1b5b3551"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3551"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363551",
            _steps(_step(7, _ev_key(1, 1114157, 64, "", 0, 0, False, "f2", "f2"))),
            _scan(7, _evlist(_ev_key(1, 1114157, 64, "", 0, 0, False, "f2", "f2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323951",
            _steps(_step(8, _ev_key(1, 1114157, 128, "", 0, 0, False, "f2", "f2"))),
            _scan(8, _evlist(_ev_key(1, 1114157, 128, "", 0, 0, False, "f2", "f2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b52",
            _steps(_step(3, _ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"))),
            _scan(3, _evlist(_ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3152",
            _steps(_step(6, _ev_multi(1114158, 0, "", 0, 0, 0, 0, "f3", "f3"))),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"), _ev_pos(0, 0)
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3352",
            _steps(_step(6, _ev_multi(1114158, 2, "", 0, 0, 2, 0, "alt+f3", "alt+f3"))),
            _scan(
                6, _evlist(_ev_key(1, 1114158, 2, "", 0, 0, False, "alt+f3", "alt+f3"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3452",
            _steps(
                _step(
                    6,
                    _ev_multi(
                        1114158, 3, "", 0, 0, 3, 0, "alt+shift+f3", "alt+shift+f3"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114158, 3, "", 0, 0, False, "alt+shift+f3", "alt+shift+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3552",
            _steps(
                _step(6, _ev_multi(1114158, 4, "", 0, 0, 4, 0, "ctrl+f3", "ctrl+f3"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3652",
            _steps(
                _step(
                    6,
                    _ev_multi(
                        1114158, 5, "", 0, 0, 5, 0, "ctrl+shift+f3", "ctrl+shift+f3"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114158, 5, "", 0, 0, False, "ctrl+shift+f3", "ctrl+shift+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3752",
            _steps(
                _step(
                    6,
                    _ev_multi(1114158, 6, "", 0, 0, 6, 0, "ctrl+alt+f3", "ctrl+alt+f3"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114158, 6, "", 0, 0, False, "ctrl+alt+f3", "ctrl+alt+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3852",
            _steps(
                _step(
                    6,
                    _ev_multi(
                        1114158,
                        7,
                        "",
                        0,
                        0,
                        7,
                        0,
                        "ctrl+alt+shift+f3",
                        "ctrl+alt+shift+f3",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f3",
                        "ctrl+alt+shift+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3952",
            _steps(
                _step(6, _ev_multi(1114158, 8, "", 0, 0, 8, 0, "meta+f3", "meta+f3"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114158, 8, "", 0, 0, False, "meta+f3", "meta+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313052",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158, 9, "", 0, 0, 9, 0, "shift+meta+f3", "shift+meta+f3"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114158, 9, "", 0, 0, False, "shift+meta+f3", "shift+meta+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313152",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158, 10, "", 0, 0, 10, 0, "alt+meta+f3", "alt+meta+f3"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114158, 10, "", 0, 0, False, "alt+meta+f3", "alt+meta+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313252",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158,
                        11,
                        "",
                        0,
                        0,
                        11,
                        0,
                        "alt+shift+meta+f3",
                        "alt+shift+meta+f3",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f3",
                        "alt+shift+meta+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313352",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158, 12, "", 0, 0, 12, 0, "ctrl+meta+f3", "ctrl+meta+f3"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114158, 12, "", 0, 0, False, "ctrl+meta+f3", "ctrl+meta+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313452",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158,
                        13,
                        "",
                        0,
                        0,
                        13,
                        0,
                        "ctrl+shift+meta+f3",
                        "ctrl+shift+meta+f3",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f3",
                        "ctrl+shift+meta+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313552",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158,
                        14,
                        "",
                        0,
                        0,
                        14,
                        0,
                        "ctrl+alt+meta+f3",
                        "ctrl+alt+meta+f3",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f3",
                        "ctrl+alt+meta+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313652",
            _steps(
                _step(
                    7,
                    _ev_multi(
                        1114158,
                        15,
                        "",
                        0,
                        0,
                        15,
                        0,
                        "ctrl+alt+shift+meta+f3",
                        "ctrl+alt+shift+meta+f3",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f3",
                        "ctrl+alt+shift+meta+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3552",
            _steps(_step(4, _ev_unk(1, "1b5b3552"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3552"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363552",
            _steps(_step(7, _ev_pos(64, 0))),
            _scan(7, _evlist(_ev_pos(64, 0))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323952",
            _steps(_step(8, _ev_pos(128, 0))),
            _scan(8, _evlist(_ev_pos(128, 0))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b53",
            _steps(_step(3, _ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(3, _evlist(_ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3153",
            _steps(_step(6, _ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(6, _evlist(_ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3253",
            _steps(
                _step(
                    6, _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3353",
            _steps(
                _step(6, _ev_key(1, 1114159, 2, "", 0, 0, False, "alt+f4", "alt+f4"))
            ),
            _scan(
                6, _evlist(_ev_key(1, 1114159, 2, "", 0, 0, False, "alt+f4", "alt+f4"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3453",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114159, 3, "", 0, 0, False, "alt+shift+f4", "alt+shift+f4"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114159, 3, "", 0, 0, False, "alt+shift+f4", "alt+shift+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3553",
            _steps(
                _step(6, _ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3653",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114159, 5, "", 0, 0, False, "ctrl+shift+f4", "ctrl+shift+f4"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114159, 5, "", 0, 0, False, "ctrl+shift+f4", "ctrl+shift+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3753",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114159, 6, "", 0, 0, False, "ctrl+alt+f4", "ctrl+alt+f4"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114159, 6, "", 0, 0, False, "ctrl+alt+f4", "ctrl+alt+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3853",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114159,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f4",
                        "ctrl+alt+shift+f4",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f4",
                        "ctrl+alt+shift+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3953",
            _steps(
                _step(6, _ev_key(1, 1114159, 8, "", 0, 0, False, "meta+f4", "meta+f4"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114159, 8, "", 0, 0, False, "meta+f4", "meta+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313053",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114159, 9, "", 0, 0, False, "shift+meta+f4", "shift+meta+f4"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114159, 9, "", 0, 0, False, "shift+meta+f4", "shift+meta+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313153",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114159, 10, "", 0, 0, False, "alt+meta+f4", "alt+meta+f4"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114159, 10, "", 0, 0, False, "alt+meta+f4", "alt+meta+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313253",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114159,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f4",
                        "alt+shift+meta+f4",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+f4",
                        "alt+shift+meta+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313353",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114159, 12, "", 0, 0, False, "ctrl+meta+f4", "ctrl+meta+f4"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114159, 12, "", 0, 0, False, "ctrl+meta+f4", "ctrl+meta+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313453",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114159,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f4",
                        "ctrl+shift+meta+f4",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+f4",
                        "ctrl+shift+meta+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313553",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114159,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f4",
                        "ctrl+alt+meta+f4",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        14,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+meta+f4",
                        "ctrl+alt+meta+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313653",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114159,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f4",
                        "ctrl+alt+shift+meta+f4",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f4",
                        "ctrl+alt+shift+meta+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3553",
            _steps(_step(4, _ev_unk(1, "1b5b3553"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3553"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363553",
            _steps(_step(7, _ev_key(1, 1114159, 64, "", 0, 0, False, "f4", "f4"))),
            _scan(7, _evlist(_ev_key(1, 1114159, 64, "", 0, 0, False, "f4", "f4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323953",
            _steps(_step(8, _ev_key(1, 1114159, 128, "", 0, 0, False, "f4", "f4"))),
            _scan(8, _evlist(_ev_key(1, 1114159, 128, "", 0, 0, False, "f4", "f4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b5a",
            _steps(
                _step(3, _ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(
                3, _evlist(_ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b315a",
            _steps(
                _step(6, _ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(
                6, _evlist(_ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b325a",
            _steps(
                _step(6, _ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(
                6, _evlist(_ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b335a",
            _steps(
                _step(
                    6,
                    _ev_key(1, 9, 3, "", 0, 0, False, "alt+shift+tab", "alt+shift+tab"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 9, 3, "", 0, 0, False, "alt+shift+tab", "alt+shift+tab")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b345a",
            _steps(
                _step(
                    6,
                    _ev_key(1, 9, 3, "", 0, 0, False, "alt+shift+tab", "alt+shift+tab"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 9, 3, "", 0, 0, False, "alt+shift+tab", "alt+shift+tab")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b355a",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 9, 5, "", 0, 0, False, "ctrl+shift+tab", "ctrl+shift+tab"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 9, 5, "", 0, 0, False, "ctrl+shift+tab", "ctrl+shift+tab"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b365a",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 9, 5, "", 0, 0, False, "ctrl+shift+tab", "ctrl+shift+tab"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 9, 5, "", 0, 0, False, "ctrl+shift+tab", "ctrl+shift+tab"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b375a",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        9,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+tab",
                        "ctrl+alt+shift+tab",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+tab",
                        "ctrl+alt+shift+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b385a",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        9,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+tab",
                        "ctrl+alt+shift+tab",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+tab",
                        "ctrl+alt+shift+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b395a",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 9, 9, "", 0, 0, False, "shift+meta+tab", "shift+meta+tab"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 9, 9, "", 0, 0, False, "shift+meta+tab", "shift+meta+tab"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31305a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 9, 9, "", 0, 0, False, "shift+meta+tab", "shift+meta+tab"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 9, 9, "", 0, 0, False, "shift+meta+tab", "shift+meta+tab"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31315a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        9,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+tab",
                        "alt+shift+meta+tab",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+tab",
                        "alt+shift+meta+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31325a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        9,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+tab",
                        "alt+shift+meta+tab",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+tab",
                        "alt+shift+meta+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31335a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        9,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+tab",
                        "ctrl+shift+meta+tab",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+tab",
                        "ctrl+shift+meta+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31345a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        9,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+tab",
                        "ctrl+shift+meta+tab",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+tab",
                        "ctrl+shift+meta+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31355a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        9,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+tab",
                        "ctrl+alt+shift+meta+tab",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+tab",
                        "ctrl+alt+shift+meta+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31365a",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        9,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+tab",
                        "ctrl+alt+shift+meta+tab",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+tab",
                        "ctrl+alt+shift+meta+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b355a",
            _steps(_step(4, _ev_unk(1, "1b5b355a"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b355a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b36355a",
            _steps(
                _step(7, _ev_key(1, 9, 65, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 9, 65, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3132395a",
            _steps(
                _step(8, _ev_key(1, 9, 129, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(
                8,
                _evlist(_ev_key(1, 9, 129, "", 0, 0, False, "shift+tab", "shift+tab")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b61",
            _steps(
                _step(
                    3, _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3161",
            _steps(
                _step(
                    6, _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3261",
            _steps(
                _step(
                    6, _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3361",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 3, "", 0, 0, False, "alt+shift+up", "alt+shift+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 3, "", 0, 0, False, "alt+shift+up", "alt+shift+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3461",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 3, "", 0, 0, False, "alt+shift+up", "alt+shift+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 3, "", 0, 0, False, "alt+shift+up", "alt+shift+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3561",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 5, "", 0, 0, False, "ctrl+shift+up", "ctrl+shift+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 5, "", 0, 0, False, "ctrl+shift+up", "ctrl+shift+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3661",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 5, "", 0, 0, False, "ctrl+shift+up", "ctrl+shift+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 5, "", 0, 0, False, "ctrl+shift+up", "ctrl+shift+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3761",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114113,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+up",
                        "ctrl+alt+shift+up",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+up",
                        "ctrl+alt+shift+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3861",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114113,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+up",
                        "ctrl+alt+shift+up",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+up",
                        "ctrl+alt+shift+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3961",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114113, 9, "", 0, 0, False, "shift+meta+up", "shift+meta+up"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114113, 9, "", 0, 0, False, "shift+meta+up", "shift+meta+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313061",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114113, 9, "", 0, 0, False, "shift+meta+up", "shift+meta+up"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114113, 9, "", 0, 0, False, "shift+meta+up", "shift+meta+up"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313161",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+up",
                        "alt+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+up",
                        "alt+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313261",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+up",
                        "alt+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+up",
                        "alt+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313361",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+up",
                        "ctrl+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+up",
                        "ctrl+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313461",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+up",
                        "ctrl+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+up",
                        "ctrl+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313561",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+up",
                        "ctrl+alt+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+up",
                        "ctrl+alt+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313661",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114113,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+up",
                        "ctrl+alt+shift+meta+up",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114113,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+up",
                        "ctrl+alt+shift+meta+up",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3561",
            _steps(_step(4, _ev_unk(1, "1b5b3561"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3561"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363561",
            _steps(
                _step(
                    7, _ev_key(1, 1114113, 65, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114113, 65, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323961",
            _steps(
                _step(
                    8, _ev_key(1, 1114113, 129, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(1, 1114113, 129, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b62",
            _steps(
                _step(
                    3,
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down"),
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3162",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3262",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3362",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+down",
                        "alt+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+down",
                        "alt+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3462",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+down",
                        "alt+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+down",
                        "alt+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3562",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+down",
                        "ctrl+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+down",
                        "ctrl+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3662",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+down",
                        "ctrl+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+down",
                        "ctrl+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3762",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+down",
                        "ctrl+alt+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+down",
                        "ctrl+alt+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3862",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+down",
                        "ctrl+alt+shift+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+down",
                        "ctrl+alt+shift+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3962",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114114,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+down",
                        "shift+meta+down",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+down",
                        "shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313062",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+down",
                        "shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+down",
                        "shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313162",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+down",
                        "alt+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+down",
                        "alt+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313262",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+down",
                        "alt+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+down",
                        "alt+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313362",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+down",
                        "ctrl+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+down",
                        "ctrl+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313462",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+down",
                        "ctrl+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+down",
                        "ctrl+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313562",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+down",
                        "ctrl+alt+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+down",
                        "ctrl+alt+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313662",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114114,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+down",
                        "ctrl+alt+shift+meta+down",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114114,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+down",
                        "ctrl+alt+shift+meta+down",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3562",
            _steps(_step(4, _ev_unk(1, "1b5b3562"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3562"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363562",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114114, 65, "", 0, 0, False, "shift+down", "shift+down"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114114, 65, "", 0, 0, False, "shift+down", "shift+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323962",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1, 1114114, 129, "", 0, 0, False, "shift+down", "shift+down"
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1, 1114114, 129, "", 0, 0, False, "shift+down", "shift+down"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b63",
            _steps(
                _step(
                    3,
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3163",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3263",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3363",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+right",
                        "alt+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+right",
                        "alt+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3463",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+right",
                        "alt+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+right",
                        "alt+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3563",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+right",
                        "ctrl+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+right",
                        "ctrl+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3663",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+right",
                        "ctrl+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+right",
                        "ctrl+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3763",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+right",
                        "ctrl+alt+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+right",
                        "ctrl+alt+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3863",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+right",
                        "ctrl+alt+shift+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+right",
                        "ctrl+alt+shift+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3963",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114115,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+right",
                        "shift+meta+right",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+right",
                        "shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313063",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+right",
                        "shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+right",
                        "shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313163",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+right",
                        "alt+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+right",
                        "alt+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313263",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+right",
                        "alt+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+right",
                        "alt+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313363",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+right",
                        "ctrl+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+right",
                        "ctrl+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313463",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+right",
                        "ctrl+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+right",
                        "ctrl+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313563",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+right",
                        "ctrl+alt+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+right",
                        "ctrl+alt+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313663",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114115,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+right",
                        "ctrl+alt+shift+meta+right",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114115,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+right",
                        "ctrl+alt+shift+meta+right",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3563",
            _steps(_step(4, _ev_unk(1, "1b5b3563"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3563"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363563",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114115, 65, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1, 1114115, 65, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323963",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1, 1114115, 129, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1, 1114115, 129, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b64",
            _steps(
                _step(
                    3,
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left"),
                )
            ),
            _scan(
                3,
                _evlist(
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3164",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3264",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3364",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+left",
                        "alt+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+left",
                        "alt+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3464",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+left",
                        "alt+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        3,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+left",
                        "alt+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3564",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+left",
                        "ctrl+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+left",
                        "ctrl+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3664",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+left",
                        "ctrl+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+left",
                        "ctrl+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3764",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+left",
                        "ctrl+alt+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+left",
                        "ctrl+alt+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3864",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+left",
                        "ctrl+alt+shift+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+left",
                        "ctrl+alt+shift+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3964",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114116,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+left",
                        "shift+meta+left",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+left",
                        "shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313064",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+left",
                        "shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        9,
                        "",
                        0,
                        0,
                        False,
                        "shift+meta+left",
                        "shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313164",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+left",
                        "alt+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+left",
                        "alt+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313264",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+left",
                        "alt+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        11,
                        "",
                        0,
                        0,
                        False,
                        "alt+shift+meta+left",
                        "alt+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313364",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+left",
                        "ctrl+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+left",
                        "ctrl+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313464",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+left",
                        "ctrl+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        13,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+meta+left",
                        "ctrl+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313564",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+left",
                        "ctrl+alt+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+left",
                        "ctrl+alt+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313664",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114116,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+left",
                        "ctrl+alt+shift+meta+left",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114116,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+left",
                        "ctrl+alt+shift+meta+left",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3564",
            _steps(_step(4, _ev_unk(1, "1b5b3564"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3564"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b363564",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1, 1114116, 65, "", 0, 0, False, "shift+left", "shift+left"
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114116, 65, "", 0, 0, False, "shift+left", "shift+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31323964",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1, 1114116, 129, "", 0, 0, False, "shift+left", "shift+left"
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1, 1114116, 129, "", 0, 0, False, "shift+left", "shift+left"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_csi_tilde_cases() raises -> List[W13Case]:
    """decode/csi_tilde_keys.json: CSI tilde keys, rxvt finals, paste markers, kitty event types.
    """
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "1b5b307e",
            _steps(_step(4, _ev_unk(1, "1b5b307e"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b307e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b303b327e",
            _steps(_step(6, _ev_unk(1, "1b5b303b327e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b303b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b303b337e",
            _steps(_step(6, _ev_unk(1, "1b5b303b337e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b303b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b303b357e",
            _steps(_step(6, _ev_unk(1, "1b5b303b357e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b303b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b303b387e",
            _steps(_step(6, _ev_unk(1, "1b5b303b387e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b303b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b303b397e",
            _steps(_step(6, _ev_unk(1, "1b5b303b397e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b303b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b303b31367e",
            _steps(_step(7, _ev_unk(1, "1b5b303b31367e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b303b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b305e",
            _steps(_step(4, _ev_unk(1, "1b5b305e"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b305e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3040",
            _steps(_step(4, _ev_unk(1, "1b5b3040"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3040"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3024",
            _steps(_step(4, _ev_unk(0, "1b5b3024"))),
            _scan(0, _evlist()),
            _scan(4, _evlist(_ev_unk(0, "1b5b3024"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b327e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b337e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114124,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+home",
                        "ctrl+alt+shift+home",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+home",
                        "ctrl+alt+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b397e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+home",
                        "ctrl+alt+shift+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+home",
                        "ctrl+alt+shift+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b315e",
            _steps(
                _step(
                    4, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3140",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114124,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+home",
                        "ctrl+shift+home",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+home",
                        "ctrl+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3124",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b327e",
            _steps(
                _step(4, _ev_key(1, 1114119, 0, "", 0, 0, False, "insert", "insert"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114119, 0, "", 0, 0, False, "insert", "insert"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323b327e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114119, 1, "", 0, 0, False, "shift+insert", "shift+insert"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114119, 1, "", 0, 0, False, "shift+insert", "shift+insert"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323b337e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114119, 2, "", 0, 0, False, "alt+insert", "alt+insert"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114119, 2, "", 0, 0, False, "alt+insert", "alt+insert")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323b357e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114119, 4, "", 0, 0, False, "ctrl+insert", "ctrl+insert"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114119, 4, "", 0, 0, False, "ctrl+insert", "ctrl+insert"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114119,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+insert",
                        "ctrl+alt+shift+insert",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114119,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+insert",
                        "ctrl+alt+shift+insert",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323b397e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114119, 8, "", 0, 0, False, "meta+insert", "meta+insert"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114119, 8, "", 0, 0, False, "meta+insert", "meta+insert"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114119,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+insert",
                        "ctrl+alt+shift+meta+insert",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114119,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+insert",
                        "ctrl+alt+shift+meta+insert",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b325e",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114119, 4, "", 0, 0, False, "ctrl+insert", "ctrl+insert"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114119, 4, "", 0, 0, False, "ctrl+insert", "ctrl+insert"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3240",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114119,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+insert",
                        "ctrl+shift+insert",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114119,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+insert",
                        "ctrl+shift+insert",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3224",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114119, 1, "", 0, 0, False, "shift+insert", "shift+insert"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114119, 1, "", 0, 0, False, "shift+insert", "shift+insert"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b337e",
            _steps(
                _step(4, _ev_key(1, 1114120, 0, "", 0, 0, False, "delete", "delete"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114120, 0, "", 0, 0, False, "delete", "delete"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b327e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114120, 1, "", 0, 0, False, "shift+delete", "shift+delete"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114120, 1, "", 0, 0, False, "shift+delete", "shift+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b337e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114120, 2, "", 0, 0, False, "alt+delete", "alt+delete"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114120, 2, "", 0, 0, False, "alt+delete", "alt+delete")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b357e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114120,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+delete",
                        "ctrl+alt+shift+delete",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114120,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+delete",
                        "ctrl+alt+shift+delete",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b397e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114120, 8, "", 0, 0, False, "meta+delete", "meta+delete"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114120, 8, "", 0, 0, False, "meta+delete", "meta+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114120,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+delete",
                        "ctrl+alt+shift+meta+delete",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114120,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+delete",
                        "ctrl+alt+shift+meta+delete",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b335e",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3340",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114120,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+delete",
                        "ctrl+shift+delete",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114120,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+delete",
                        "ctrl+shift+delete",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3324",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114120, 1, "", 0, 0, False, "shift+delete", "shift+delete"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114120, 1, "", 0, 0, False, "shift+delete", "shift+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b327e",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114125,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+end",
                        "ctrl+alt+shift+end",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+end",
                        "ctrl+alt+shift+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b397e",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+end",
                        "ctrl+alt+shift+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+end",
                        "ctrl+alt+shift+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b345e",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3440",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114125,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+end",
                        "ctrl+shift+end",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+end",
                        "ctrl+shift+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3424",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b357e",
            _steps(_step(4, _ev_key(1, 1114122, 0, "", 0, 0, False, "pgup", "pgup"))),
            _scan(4, _evlist(_ev_key(1, 1114122, 0, "", 0, 0, False, "pgup", "pgup"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b353b327e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114122, 1, "", 0, 0, False, "shift+pgup", "shift+pgup"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114122, 1, "", 0, 0, False, "shift+pgup", "shift+pgup")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b353b337e",
            _steps(
                _step(
                    6, _ev_key(1, 1114122, 2, "", 0, 0, False, "alt+pgup", "alt+pgup")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114122, 2, "", 0, 0, False, "alt+pgup", "alt+pgup")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b353b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114122, 4, "", 0, 0, False, "ctrl+pgup", "ctrl+pgup")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114122, 4, "", 0, 0, False, "ctrl+pgup", "ctrl+pgup")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b353b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114122,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+pgup",
                        "ctrl+alt+shift+pgup",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114122,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+pgup",
                        "ctrl+alt+shift+pgup",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b353b397e",
            _steps(
                _step(
                    6, _ev_key(1, 1114122, 8, "", 0, 0, False, "meta+pgup", "meta+pgup")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114122, 8, "", 0, 0, False, "meta+pgup", "meta+pgup")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b353b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114122,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+pgup",
                        "ctrl+alt+shift+meta+pgup",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114122,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+pgup",
                        "ctrl+alt+shift+meta+pgup",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b355e",
            _steps(
                _step(
                    4, _ev_key(1, 1114122, 4, "", 0, 0, False, "ctrl+pgup", "ctrl+pgup")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114122, 4, "", 0, 0, False, "ctrl+pgup", "ctrl+pgup")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3540",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114122,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+pgup",
                        "ctrl+shift+pgup",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114122,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+pgup",
                        "ctrl+shift+pgup",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3524",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114122, 1, "", 0, 0, False, "shift+pgup", "shift+pgup"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114122, 1, "", 0, 0, False, "shift+pgup", "shift+pgup")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b367e",
            _steps(
                _step(4, _ev_key(1, 1114123, 0, "", 0, 0, False, "pgdown", "pgdown"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114123, 0, "", 0, 0, False, "pgdown", "pgdown"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b363b327e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114123, 1, "", 0, 0, False, "shift+pgdown", "shift+pgdown"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114123, 1, "", 0, 0, False, "shift+pgdown", "shift+pgdown"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b363b337e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114123, 2, "", 0, 0, False, "alt+pgdown", "alt+pgdown"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114123, 2, "", 0, 0, False, "alt+pgdown", "alt+pgdown")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b363b357e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114123, 4, "", 0, 0, False, "ctrl+pgdown", "ctrl+pgdown"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114123, 4, "", 0, 0, False, "ctrl+pgdown", "ctrl+pgdown"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b363b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114123,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+pgdown",
                        "ctrl+alt+shift+pgdown",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114123,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+pgdown",
                        "ctrl+alt+shift+pgdown",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b363b397e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1, 1114123, 8, "", 0, 0, False, "meta+pgdown", "meta+pgdown"
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1, 1114123, 8, "", 0, 0, False, "meta+pgdown", "meta+pgdown"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b363b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114123,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+pgdown",
                        "ctrl+alt+shift+meta+pgdown",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114123,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+pgdown",
                        "ctrl+alt+shift+meta+pgdown",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b365e",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114123, 4, "", 0, 0, False, "ctrl+pgdown", "ctrl+pgdown"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114123, 4, "", 0, 0, False, "ctrl+pgdown", "ctrl+pgdown"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3640",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114123,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+pgdown",
                        "ctrl+shift+pgdown",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114123,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+pgdown",
                        "ctrl+shift+pgdown",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3624",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114123, 1, "", 0, 0, False, "shift+pgdown", "shift+pgdown"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114123, 1, "", 0, 0, False, "shift+pgdown", "shift+pgdown"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b377e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b373b327e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b373b337e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b373b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b373b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114124,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+home",
                        "ctrl+alt+shift+home",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+home",
                        "ctrl+alt+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b373b397e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b373b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114124,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+home",
                        "ctrl+alt+shift+meta+home",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+home",
                        "ctrl+alt+shift+meta+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b375e",
            _steps(
                _step(
                    4, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3740",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114124,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+home",
                        "ctrl+shift+home",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114124,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+home",
                        "ctrl+shift+home",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3724",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b387e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b383b327e",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b383b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b383b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b383b387e",
            _steps(
                _step(
                    6,
                    _ev_key(
                        1,
                        1114125,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+end",
                        "ctrl+alt+shift+end",
                    ),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+end",
                        "ctrl+alt+shift+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b383b397e",
            _steps(
                _step(
                    6, _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b383b31367e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114125,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+end",
                        "ctrl+alt+shift+meta+end",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+end",
                        "ctrl+alt+shift+meta+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b385e",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3840",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1,
                        1114125,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+end",
                        "ctrl+shift+end",
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1,
                        1114125,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+end",
                        "ctrl+shift+end",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3824",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b397e",
            _steps(_step(4, _ev_unk(1, "1b5b397e"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b393b327e",
            _steps(_step(6, _ev_unk(1, "1b5b393b327e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b393b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b393b337e",
            _steps(_step(6, _ev_unk(1, "1b5b393b337e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b393b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b393b357e",
            _steps(_step(6, _ev_unk(1, "1b5b393b357e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b393b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b393b387e",
            _steps(_step(6, _ev_unk(1, "1b5b393b387e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b393b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b393b397e",
            _steps(_step(6, _ev_unk(1, "1b5b393b397e"))),
            _scan(6, _evlist(_ev_unk(1, "1b5b393b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b393b31367e",
            _steps(_step(7, _ev_unk(1, "1b5b393b31367e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b393b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b395e",
            _steps(_step(4, _ev_unk(1, "1b5b395e"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b395e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3940",
            _steps(_step(4, _ev_unk(1, "1b5b3940"))),
            _scan(4, _evlist(_ev_unk(1, "1b5b3940"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3924",
            _steps(_step(4, _ev_unk(0, "1b5b3924"))),
            _scan(0, _evlist()),
            _scan(4, _evlist(_ev_unk(0, "1b5b3924"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31307e",
            _steps(_step(5, _ev_unk(1, "1b5b31307e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b31307e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31303b327e",
            _steps(_step(7, _ev_unk(1, "1b5b31303b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31303b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31303b337e",
            _steps(_step(7, _ev_unk(1, "1b5b31303b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31303b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31303b357e",
            _steps(_step(7, _ev_unk(1, "1b5b31303b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31303b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31303b387e",
            _steps(_step(7, _ev_unk(1, "1b5b31303b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31303b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31303b397e",
            _steps(_step(7, _ev_unk(1, "1b5b31303b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31303b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31303b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b31303b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b31303b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31305e",
            _steps(_step(5, _ev_unk(1, "1b5b31305e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b31305e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313040",
            _steps(_step(5, _ev_unk(1, "1b5b313040"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b313040"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313024",
            _steps(_step(5, _ev_unk(0, "1b5b313024"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b313024"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31317e",
            _steps(_step(5, _ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(5, _evlist(_ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31313b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31313b337e",
            _steps(
                _step(7, _ev_key(1, 1114156, 2, "", 0, 0, False, "alt+f1", "alt+f1"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114156, 2, "", 0, 0, False, "alt+f1", "alt+f1"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31313b357e",
            _steps(
                _step(7, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31313b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114156,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f1",
                        "ctrl+alt+shift+f1",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f1",
                        "ctrl+alt+shift+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31313b397e",
            _steps(
                _step(7, _ev_key(1, 1114156, 8, "", 0, 0, False, "meta+f1", "meta+f1"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114156, 8, "", 0, 0, False, "meta+f1", "meta+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31313b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114156,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f1",
                        "ctrl+alt+shift+meta+f1",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114156,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f1",
                        "ctrl+alt+shift+meta+f1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313140",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114156, 5, "", 0, 0, False, "ctrl+shift+f1", "ctrl+shift+f1"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114156, 5, "", 0, 0, False, "ctrl+shift+f1", "ctrl+shift+f1"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313124",
            _steps(
                _step(
                    5, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31327e",
            _steps(_step(5, _ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(5, _evlist(_ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31323b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31323b337e",
            _steps(
                _step(7, _ev_key(1, 1114157, 2, "", 0, 0, False, "alt+f2", "alt+f2"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114157, 2, "", 0, 0, False, "alt+f2", "alt+f2"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31323b357e",
            _steps(
                _step(7, _ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31323b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114157,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f2",
                        "ctrl+alt+shift+f2",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f2",
                        "ctrl+alt+shift+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31323b397e",
            _steps(
                _step(7, _ev_key(1, 1114157, 8, "", 0, 0, False, "meta+f2", "meta+f2"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114157, 8, "", 0, 0, False, "meta+f2", "meta+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31323b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114157,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f2",
                        "ctrl+alt+shift+meta+f2",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114157,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f2",
                        "ctrl+alt+shift+meta+f2",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31325e",
            _steps(
                _step(5, _ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313240",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114157, 5, "", 0, 0, False, "ctrl+shift+f2", "ctrl+shift+f2"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114157, 5, "", 0, 0, False, "ctrl+shift+f2", "ctrl+shift+f2"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313224",
            _steps(
                _step(
                    5, _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31337e",
            _steps(_step(5, _ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"))),
            _scan(5, _evlist(_ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31333b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31333b337e",
            _steps(
                _step(7, _ev_key(1, 1114158, 2, "", 0, 0, False, "alt+f3", "alt+f3"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114158, 2, "", 0, 0, False, "alt+f3", "alt+f3"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31333b357e",
            _steps(
                _step(7, _ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31333b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114158,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f3",
                        "ctrl+alt+shift+f3",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f3",
                        "ctrl+alt+shift+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31333b397e",
            _steps(
                _step(7, _ev_key(1, 1114158, 8, "", 0, 0, False, "meta+f3", "meta+f3"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114158, 8, "", 0, 0, False, "meta+f3", "meta+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31333b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114158,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f3",
                        "ctrl+alt+shift+meta+f3",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114158,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f3",
                        "ctrl+alt+shift+meta+f3",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31335e",
            _steps(
                _step(5, _ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313340",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114158, 5, "", 0, 0, False, "ctrl+shift+f3", "ctrl+shift+f3"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114158, 5, "", 0, 0, False, "ctrl+shift+f3", "ctrl+shift+f3"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313324",
            _steps(
                _step(
                    5, _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31347e",
            _steps(_step(5, _ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(5, _evlist(_ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31343b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31343b337e",
            _steps(
                _step(7, _ev_key(1, 1114159, 2, "", 0, 0, False, "alt+f4", "alt+f4"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114159, 2, "", 0, 0, False, "alt+f4", "alt+f4"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31343b357e",
            _steps(
                _step(7, _ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31343b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114159,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f4",
                        "ctrl+alt+shift+f4",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f4",
                        "ctrl+alt+shift+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31343b397e",
            _steps(
                _step(7, _ev_key(1, 1114159, 8, "", 0, 0, False, "meta+f4", "meta+f4"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114159, 8, "", 0, 0, False, "meta+f4", "meta+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31343b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114159,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f4",
                        "ctrl+alt+shift+meta+f4",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114159,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f4",
                        "ctrl+alt+shift+meta+f4",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31345e",
            _steps(
                _step(5, _ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313440",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114159, 5, "", 0, 0, False, "ctrl+shift+f4", "ctrl+shift+f4"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114159, 5, "", 0, 0, False, "ctrl+shift+f4", "ctrl+shift+f4"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313424",
            _steps(
                _step(
                    5, _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31357e",
            _steps(_step(5, _ev_key(1, 1114160, 0, "", 0, 0, False, "f5", "f5"))),
            _scan(5, _evlist(_ev_key(1, 1114160, 0, "", 0, 0, False, "f5", "f5"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b337e",
            _steps(
                _step(7, _ev_key(1, 1114160, 2, "", 0, 0, False, "alt+f5", "alt+f5"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114160, 2, "", 0, 0, False, "alt+f5", "alt+f5"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b357e",
            _steps(
                _step(7, _ev_key(1, 1114160, 4, "", 0, 0, False, "ctrl+f5", "ctrl+f5"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114160, 4, "", 0, 0, False, "ctrl+f5", "ctrl+f5")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114160,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f5",
                        "ctrl+alt+shift+f5",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114160,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f5",
                        "ctrl+alt+shift+f5",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b397e",
            _steps(
                _step(7, _ev_key(1, 1114160, 8, "", 0, 0, False, "meta+f5", "meta+f5"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114160, 8, "", 0, 0, False, "meta+f5", "meta+f5")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114160,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f5",
                        "ctrl+alt+shift+meta+f5",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114160,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f5",
                        "ctrl+alt+shift+meta+f5",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31355e",
            _steps(
                _step(5, _ev_key(1, 1114160, 4, "", 0, 0, False, "ctrl+f5", "ctrl+f5"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114160, 4, "", 0, 0, False, "ctrl+f5", "ctrl+f5")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313540",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114160, 5, "", 0, 0, False, "ctrl+shift+f5", "ctrl+shift+f5"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114160, 5, "", 0, 0, False, "ctrl+shift+f5", "ctrl+shift+f5"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313524",
            _steps(
                _step(
                    5, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31367e",
            _steps(_step(5, _ev_unk(1, "1b5b31367e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31363b327e",
            _steps(_step(7, _ev_unk(1, "1b5b31363b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31363b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31363b337e",
            _steps(_step(7, _ev_unk(1, "1b5b31363b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31363b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31363b357e",
            _steps(_step(7, _ev_unk(1, "1b5b31363b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31363b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31363b387e",
            _steps(_step(7, _ev_unk(1, "1b5b31363b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31363b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31363b397e",
            _steps(_step(7, _ev_unk(1, "1b5b31363b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b31363b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31363b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b31363b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b31363b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31365e",
            _steps(_step(5, _ev_unk(1, "1b5b31365e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b31365e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313640",
            _steps(_step(5, _ev_unk(1, "1b5b313640"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b313640"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313624",
            _steps(_step(5, _ev_unk(0, "1b5b313624"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b313624"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31377e",
            _steps(_step(5, _ev_key(1, 1114161, 0, "", 0, 0, False, "f6", "f6"))),
            _scan(5, _evlist(_ev_key(1, 1114161, 0, "", 0, 0, False, "f6", "f6"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31373b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114161, 1, "", 0, 0, False, "shift+f6", "shift+f6")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114161, 1, "", 0, 0, False, "shift+f6", "shift+f6")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31373b337e",
            _steps(
                _step(7, _ev_key(1, 1114161, 2, "", 0, 0, False, "alt+f6", "alt+f6"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114161, 2, "", 0, 0, False, "alt+f6", "alt+f6"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31373b357e",
            _steps(
                _step(7, _ev_key(1, 1114161, 4, "", 0, 0, False, "ctrl+f6", "ctrl+f6"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114161, 4, "", 0, 0, False, "ctrl+f6", "ctrl+f6")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31373b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114161,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f6",
                        "ctrl+alt+shift+f6",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114161,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f6",
                        "ctrl+alt+shift+f6",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31373b397e",
            _steps(
                _step(7, _ev_key(1, 1114161, 8, "", 0, 0, False, "meta+f6", "meta+f6"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114161, 8, "", 0, 0, False, "meta+f6", "meta+f6")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31373b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114161,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f6",
                        "ctrl+alt+shift+meta+f6",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114161,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f6",
                        "ctrl+alt+shift+meta+f6",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31375e",
            _steps(
                _step(5, _ev_key(1, 1114161, 4, "", 0, 0, False, "ctrl+f6", "ctrl+f6"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114161, 4, "", 0, 0, False, "ctrl+f6", "ctrl+f6")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313740",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114161, 5, "", 0, 0, False, "ctrl+shift+f6", "ctrl+shift+f6"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114161, 5, "", 0, 0, False, "ctrl+shift+f6", "ctrl+shift+f6"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313724",
            _steps(
                _step(
                    5, _ev_key(1, 1114161, 1, "", 0, 0, False, "shift+f6", "shift+f6")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114161, 1, "", 0, 0, False, "shift+f6", "shift+f6")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31387e",
            _steps(_step(5, _ev_key(1, 1114162, 0, "", 0, 0, False, "f7", "f7"))),
            _scan(5, _evlist(_ev_key(1, 1114162, 0, "", 0, 0, False, "f7", "f7"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31383b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114162, 1, "", 0, 0, False, "shift+f7", "shift+f7")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114162, 1, "", 0, 0, False, "shift+f7", "shift+f7")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31383b337e",
            _steps(
                _step(7, _ev_key(1, 1114162, 2, "", 0, 0, False, "alt+f7", "alt+f7"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114162, 2, "", 0, 0, False, "alt+f7", "alt+f7"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31383b357e",
            _steps(
                _step(7, _ev_key(1, 1114162, 4, "", 0, 0, False, "ctrl+f7", "ctrl+f7"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114162, 4, "", 0, 0, False, "ctrl+f7", "ctrl+f7")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31383b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114162,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f7",
                        "ctrl+alt+shift+f7",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114162,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f7",
                        "ctrl+alt+shift+f7",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31383b397e",
            _steps(
                _step(7, _ev_key(1, 1114162, 8, "", 0, 0, False, "meta+f7", "meta+f7"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114162, 8, "", 0, 0, False, "meta+f7", "meta+f7")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31383b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114162,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f7",
                        "ctrl+alt+shift+meta+f7",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114162,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f7",
                        "ctrl+alt+shift+meta+f7",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31385e",
            _steps(
                _step(5, _ev_key(1, 1114162, 4, "", 0, 0, False, "ctrl+f7", "ctrl+f7"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114162, 4, "", 0, 0, False, "ctrl+f7", "ctrl+f7")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313840",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114162, 5, "", 0, 0, False, "ctrl+shift+f7", "ctrl+shift+f7"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114162, 5, "", 0, 0, False, "ctrl+shift+f7", "ctrl+shift+f7"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313824",
            _steps(
                _step(
                    5, _ev_key(1, 1114162, 1, "", 0, 0, False, "shift+f7", "shift+f7")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114162, 1, "", 0, 0, False, "shift+f7", "shift+f7")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31397e",
            _steps(_step(5, _ev_key(1, 1114163, 0, "", 0, 0, False, "f8", "f8"))),
            _scan(5, _evlist(_ev_key(1, 1114163, 0, "", 0, 0, False, "f8", "f8"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31393b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114163, 1, "", 0, 0, False, "shift+f8", "shift+f8")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114163, 1, "", 0, 0, False, "shift+f8", "shift+f8")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31393b337e",
            _steps(
                _step(7, _ev_key(1, 1114163, 2, "", 0, 0, False, "alt+f8", "alt+f8"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114163, 2, "", 0, 0, False, "alt+f8", "alt+f8"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31393b357e",
            _steps(
                _step(7, _ev_key(1, 1114163, 4, "", 0, 0, False, "ctrl+f8", "ctrl+f8"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114163, 4, "", 0, 0, False, "ctrl+f8", "ctrl+f8")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31393b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114163,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f8",
                        "ctrl+alt+shift+f8",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114163,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f8",
                        "ctrl+alt+shift+f8",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31393b397e",
            _steps(
                _step(7, _ev_key(1, 1114163, 8, "", 0, 0, False, "meta+f8", "meta+f8"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114163, 8, "", 0, 0, False, "meta+f8", "meta+f8")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31393b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114163,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f8",
                        "ctrl+alt+shift+meta+f8",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114163,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f8",
                        "ctrl+alt+shift+meta+f8",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31395e",
            _steps(
                _step(5, _ev_key(1, 1114163, 4, "", 0, 0, False, "ctrl+f8", "ctrl+f8"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114163, 4, "", 0, 0, False, "ctrl+f8", "ctrl+f8")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313940",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114163, 5, "", 0, 0, False, "ctrl+shift+f8", "ctrl+shift+f8"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114163, 5, "", 0, 0, False, "ctrl+shift+f8", "ctrl+shift+f8"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313924",
            _steps(
                _step(
                    5, _ev_key(1, 1114163, 1, "", 0, 0, False, "shift+f8", "shift+f8")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114163, 1, "", 0, 0, False, "shift+f8", "shift+f8")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32307e",
            _steps(_step(5, _ev_key(1, 1114164, 0, "", 0, 0, False, "f9", "f9"))),
            _scan(5, _evlist(_ev_key(1, 1114164, 0, "", 0, 0, False, "f9", "f9"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32303b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114164, 1, "", 0, 0, False, "shift+f9", "shift+f9")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114164, 1, "", 0, 0, False, "shift+f9", "shift+f9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32303b337e",
            _steps(
                _step(7, _ev_key(1, 1114164, 2, "", 0, 0, False, "alt+f9", "alt+f9"))
            ),
            _scan(
                7, _evlist(_ev_key(1, 1114164, 2, "", 0, 0, False, "alt+f9", "alt+f9"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32303b357e",
            _steps(
                _step(7, _ev_key(1, 1114164, 4, "", 0, 0, False, "ctrl+f9", "ctrl+f9"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114164, 4, "", 0, 0, False, "ctrl+f9", "ctrl+f9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32303b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114164,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f9",
                        "ctrl+alt+shift+f9",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114164,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f9",
                        "ctrl+alt+shift+f9",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32303b397e",
            _steps(
                _step(7, _ev_key(1, 1114164, 8, "", 0, 0, False, "meta+f9", "meta+f9"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114164, 8, "", 0, 0, False, "meta+f9", "meta+f9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32303b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114164,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f9",
                        "ctrl+alt+shift+meta+f9",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114164,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f9",
                        "ctrl+alt+shift+meta+f9",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32305e",
            _steps(
                _step(5, _ev_key(1, 1114164, 4, "", 0, 0, False, "ctrl+f9", "ctrl+f9"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114164, 4, "", 0, 0, False, "ctrl+f9", "ctrl+f9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323040",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1, 1114164, 5, "", 0, 0, False, "ctrl+shift+f9", "ctrl+shift+f9"
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1, 1114164, 5, "", 0, 0, False, "ctrl+shift+f9", "ctrl+shift+f9"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323024",
            _steps(
                _step(
                    5, _ev_key(1, 1114164, 1, "", 0, 0, False, "shift+f9", "shift+f9")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114164, 1, "", 0, 0, False, "shift+f9", "shift+f9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32317e",
            _steps(_step(5, _ev_key(1, 1114165, 0, "", 0, 0, False, "f10", "f10"))),
            _scan(5, _evlist(_ev_key(1, 1114165, 0, "", 0, 0, False, "f10", "f10"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32313b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114165, 1, "", 0, 0, False, "shift+f10", "shift+f10")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114165, 1, "", 0, 0, False, "shift+f10", "shift+f10")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32313b337e",
            _steps(
                _step(7, _ev_key(1, 1114165, 2, "", 0, 0, False, "alt+f10", "alt+f10"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114165, 2, "", 0, 0, False, "alt+f10", "alt+f10")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32313b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114165, 4, "", 0, 0, False, "ctrl+f10", "ctrl+f10")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114165, 4, "", 0, 0, False, "ctrl+f10", "ctrl+f10")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32313b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114165,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f10",
                        "ctrl+alt+shift+f10",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114165,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f10",
                        "ctrl+alt+shift+f10",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32313b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114165, 8, "", 0, 0, False, "meta+f10", "meta+f10")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114165, 8, "", 0, 0, False, "meta+f10", "meta+f10")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32313b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114165,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f10",
                        "ctrl+alt+shift+meta+f10",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114165,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f10",
                        "ctrl+alt+shift+meta+f10",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32315e",
            _steps(
                _step(
                    5, _ev_key(1, 1114165, 4, "", 0, 0, False, "ctrl+f10", "ctrl+f10")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114165, 4, "", 0, 0, False, "ctrl+f10", "ctrl+f10")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323140",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114165,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f10",
                        "ctrl+shift+f10",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114165,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f10",
                        "ctrl+shift+f10",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323124",
            _steps(
                _step(
                    5, _ev_key(1, 1114165, 1, "", 0, 0, False, "shift+f10", "shift+f10")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114165, 1, "", 0, 0, False, "shift+f10", "shift+f10")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32327e",
            _steps(_step(5, _ev_unk(1, "1b5b32327e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b32327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32323b327e",
            _steps(_step(7, _ev_unk(1, "1b5b32323b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32323b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32323b337e",
            _steps(_step(7, _ev_unk(1, "1b5b32323b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32323b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32323b357e",
            _steps(_step(7, _ev_unk(1, "1b5b32323b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32323b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32323b387e",
            _steps(_step(7, _ev_unk(1, "1b5b32323b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32323b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32323b397e",
            _steps(_step(7, _ev_unk(1, "1b5b32323b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32323b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32323b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b32323b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b32323b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32325e",
            _steps(_step(5, _ev_unk(1, "1b5b32325e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b32325e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323240",
            _steps(_step(5, _ev_unk(1, "1b5b323240"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b323240"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323224",
            _steps(_step(5, _ev_unk(0, "1b5b323224"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b323224"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32337e",
            _steps(_step(5, _ev_key(1, 1114166, 0, "", 0, 0, False, "f11", "f11"))),
            _scan(5, _evlist(_ev_key(1, 1114166, 0, "", 0, 0, False, "f11", "f11"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 1, "", 0, 0, False, "shift+f11", "shift+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 1, "", 0, 0, False, "shift+f11", "shift+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b337e",
            _steps(
                _step(7, _ev_key(1, 1114166, 2, "", 0, 0, False, "alt+f11", "alt+f11"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114166, 2, "", 0, 0, False, "alt+f11", "alt+f11")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114166,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f11",
                        "ctrl+alt+shift+f11",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114166,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f11",
                        "ctrl+alt+shift+f11",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 8, "", 0, 0, False, "meta+f11", "meta+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 8, "", 0, 0, False, "meta+f11", "meta+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114166,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f11",
                        "ctrl+alt+shift+meta+f11",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114166,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f11",
                        "ctrl+alt+shift+meta+f11",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32335e",
            _steps(
                _step(
                    5, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323340",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114166,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f11",
                        "ctrl+shift+f11",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114166,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f11",
                        "ctrl+shift+f11",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323324",
            _steps(
                _step(
                    5, _ev_key(1, 1114166, 1, "", 0, 0, False, "shift+f11", "shift+f11")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114166, 1, "", 0, 0, False, "shift+f11", "shift+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32347e",
            _steps(_step(5, _ev_key(1, 1114167, 0, "", 0, 0, False, "f12", "f12"))),
            _scan(5, _evlist(_ev_key(1, 1114167, 0, "", 0, 0, False, "f12", "f12"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32343b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114167, 1, "", 0, 0, False, "shift+f12", "shift+f12")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114167, 1, "", 0, 0, False, "shift+f12", "shift+f12")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32343b337e",
            _steps(
                _step(7, _ev_key(1, 1114167, 2, "", 0, 0, False, "alt+f12", "alt+f12"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114167, 2, "", 0, 0, False, "alt+f12", "alt+f12")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32343b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114167, 4, "", 0, 0, False, "ctrl+f12", "ctrl+f12")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114167, 4, "", 0, 0, False, "ctrl+f12", "ctrl+f12")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32343b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114167,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f12",
                        "ctrl+alt+shift+f12",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114167,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f12",
                        "ctrl+alt+shift+f12",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32343b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114167, 8, "", 0, 0, False, "meta+f12", "meta+f12")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114167, 8, "", 0, 0, False, "meta+f12", "meta+f12")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32343b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114167,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f12",
                        "ctrl+alt+shift+meta+f12",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114167,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f12",
                        "ctrl+alt+shift+meta+f12",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32345e",
            _steps(
                _step(
                    5, _ev_key(1, 1114167, 4, "", 0, 0, False, "ctrl+f12", "ctrl+f12")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114167, 4, "", 0, 0, False, "ctrl+f12", "ctrl+f12")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323440",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114167,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f12",
                        "ctrl+shift+f12",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114167,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f12",
                        "ctrl+shift+f12",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323424",
            _steps(
                _step(
                    5, _ev_key(1, 1114167, 1, "", 0, 0, False, "shift+f12", "shift+f12")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114167, 1, "", 0, 0, False, "shift+f12", "shift+f12")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114168, 1, "", 0, 0, False, "shift+f13", "shift+f13")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114168, 1, "", 0, 0, False, "shift+f13", "shift+f13")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32353b337e",
            _steps(
                _step(7, _ev_key(1, 1114168, 2, "", 0, 0, False, "alt+f13", "alt+f13"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114168, 2, "", 0, 0, False, "alt+f13", "alt+f13")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32353b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114168, 4, "", 0, 0, False, "ctrl+f13", "ctrl+f13")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114168, 4, "", 0, 0, False, "ctrl+f13", "ctrl+f13")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32353b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114168,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f13",
                        "ctrl+alt+shift+f13",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114168,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f13",
                        "ctrl+alt+shift+f13",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32353b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114168, 8, "", 0, 0, False, "meta+f13", "meta+f13")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114168, 8, "", 0, 0, False, "meta+f13", "meta+f13")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32353b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114168,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f13",
                        "ctrl+alt+shift+meta+f13",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114168,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f13",
                        "ctrl+alt+shift+meta+f13",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32355e",
            _steps(
                _step(
                    5, _ev_key(1, 1114168, 4, "", 0, 0, False, "ctrl+f13", "ctrl+f13")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114168, 4, "", 0, 0, False, "ctrl+f13", "ctrl+f13")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323540",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114168,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f13",
                        "ctrl+shift+f13",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114168,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f13",
                        "ctrl+shift+f13",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323524",
            _steps(
                _step(
                    5, _ev_key(1, 1114168, 1, "", 0, 0, False, "shift+f13", "shift+f13")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114168, 1, "", 0, 0, False, "shift+f13", "shift+f13")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32367e",
            _steps(_step(5, _ev_key(1, 1114169, 0, "", 0, 0, False, "f14", "f14"))),
            _scan(5, _evlist(_ev_key(1, 1114169, 0, "", 0, 0, False, "f14", "f14"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32363b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114169, 1, "", 0, 0, False, "shift+f14", "shift+f14")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114169, 1, "", 0, 0, False, "shift+f14", "shift+f14")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32363b337e",
            _steps(
                _step(7, _ev_key(1, 1114169, 2, "", 0, 0, False, "alt+f14", "alt+f14"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114169, 2, "", 0, 0, False, "alt+f14", "alt+f14")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32363b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114169, 4, "", 0, 0, False, "ctrl+f14", "ctrl+f14")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114169, 4, "", 0, 0, False, "ctrl+f14", "ctrl+f14")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32363b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114169,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f14",
                        "ctrl+alt+shift+f14",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114169,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f14",
                        "ctrl+alt+shift+f14",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32363b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114169, 8, "", 0, 0, False, "meta+f14", "meta+f14")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114169, 8, "", 0, 0, False, "meta+f14", "meta+f14")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32363b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114169,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f14",
                        "ctrl+alt+shift+meta+f14",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114169,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f14",
                        "ctrl+alt+shift+meta+f14",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32365e",
            _steps(
                _step(
                    5, _ev_key(1, 1114169, 4, "", 0, 0, False, "ctrl+f14", "ctrl+f14")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114169, 4, "", 0, 0, False, "ctrl+f14", "ctrl+f14")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323640",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114169,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f14",
                        "ctrl+shift+f14",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114169,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f14",
                        "ctrl+shift+f14",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323624",
            _steps(
                _step(
                    5, _ev_key(1, 1114169, 1, "", 0, 0, False, "shift+f14", "shift+f14")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114169, 1, "", 0, 0, False, "shift+f14", "shift+f14")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32377e",
            _steps(_step(5, _ev_unk(1, "1b5b32377e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b32377e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b327e",
            _steps(_step(7, _ev_unk(1, "1b5b32373b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32373b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b337e",
            _steps(_step(7, _ev_unk(1, "1b5b32373b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32373b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b357e",
            _steps(_step(7, _ev_unk(1, "1b5b32373b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32373b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b387e",
            _steps(_step(7, _ev_unk(1, "1b5b32373b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32373b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b397e",
            _steps(_step(7, _ev_unk(1, "1b5b32373b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32373b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b32373b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b32373b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32375e",
            _steps(_step(5, _ev_unk(1, "1b5b32375e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b32375e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323740",
            _steps(_step(5, _ev_unk(1, "1b5b323740"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b323740"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323724",
            _steps(_step(5, _ev_unk(0, "1b5b323724"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b323724"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32387e",
            _steps(_step(5, _ev_key(1, 1114170, 0, "", 0, 0, False, "f15", "f15"))),
            _scan(5, _evlist(_ev_key(1, 1114170, 0, "", 0, 0, False, "f15", "f15"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32383b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114170, 1, "", 0, 0, False, "shift+f15", "shift+f15")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114170, 1, "", 0, 0, False, "shift+f15", "shift+f15")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32383b337e",
            _steps(
                _step(7, _ev_key(1, 1114170, 2, "", 0, 0, False, "alt+f15", "alt+f15"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114170, 2, "", 0, 0, False, "alt+f15", "alt+f15")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32383b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114170, 4, "", 0, 0, False, "ctrl+f15", "ctrl+f15")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114170, 4, "", 0, 0, False, "ctrl+f15", "ctrl+f15")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32383b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114170,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f15",
                        "ctrl+alt+shift+f15",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114170,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f15",
                        "ctrl+alt+shift+f15",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32383b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114170, 8, "", 0, 0, False, "meta+f15", "meta+f15")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114170, 8, "", 0, 0, False, "meta+f15", "meta+f15")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32383b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114170,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f15",
                        "ctrl+alt+shift+meta+f15",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114170,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f15",
                        "ctrl+alt+shift+meta+f15",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32385e",
            _steps(
                _step(
                    5, _ev_key(1, 1114170, 4, "", 0, 0, False, "ctrl+f15", "ctrl+f15")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114170, 4, "", 0, 0, False, "ctrl+f15", "ctrl+f15")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323840",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114170,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f15",
                        "ctrl+shift+f15",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114170,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f15",
                        "ctrl+shift+f15",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323824",
            _steps(
                _step(
                    5, _ev_key(1, 1114170, 1, "", 0, 0, False, "shift+f15", "shift+f15")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114170, 1, "", 0, 0, False, "shift+f15", "shift+f15")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32397e",
            _steps(_step(5, _ev_key(1, 1114171, 0, "", 0, 0, False, "f16", "f16"))),
            _scan(5, _evlist(_ev_key(1, 1114171, 0, "", 0, 0, False, "f16", "f16"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32393b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114171, 1, "", 0, 0, False, "shift+f16", "shift+f16")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114171, 1, "", 0, 0, False, "shift+f16", "shift+f16")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32393b337e",
            _steps(
                _step(7, _ev_key(1, 1114171, 2, "", 0, 0, False, "alt+f16", "alt+f16"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114171, 2, "", 0, 0, False, "alt+f16", "alt+f16")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32393b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114171, 4, "", 0, 0, False, "ctrl+f16", "ctrl+f16")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114171, 4, "", 0, 0, False, "ctrl+f16", "ctrl+f16")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32393b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114171,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f16",
                        "ctrl+alt+shift+f16",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114171,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f16",
                        "ctrl+alt+shift+f16",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32393b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114171, 8, "", 0, 0, False, "meta+f16", "meta+f16")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114171, 8, "", 0, 0, False, "meta+f16", "meta+f16")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32393b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114171,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f16",
                        "ctrl+alt+shift+meta+f16",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114171,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f16",
                        "ctrl+alt+shift+meta+f16",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32395e",
            _steps(
                _step(
                    5, _ev_key(1, 1114171, 4, "", 0, 0, False, "ctrl+f16", "ctrl+f16")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114171, 4, "", 0, 0, False, "ctrl+f16", "ctrl+f16")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323940",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114171,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f16",
                        "ctrl+shift+f16",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114171,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f16",
                        "ctrl+shift+f16",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b323924",
            _steps(
                _step(
                    5, _ev_key(1, 1114171, 1, "", 0, 0, False, "shift+f16", "shift+f16")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114171, 1, "", 0, 0, False, "shift+f16", "shift+f16")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33307e",
            _steps(_step(5, _ev_unk(1, "1b5b33307e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b33307e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33303b327e",
            _steps(_step(7, _ev_unk(1, "1b5b33303b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33303b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33303b337e",
            _steps(_step(7, _ev_unk(1, "1b5b33303b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33303b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33303b357e",
            _steps(_step(7, _ev_unk(1, "1b5b33303b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33303b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33303b387e",
            _steps(_step(7, _ev_unk(1, "1b5b33303b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33303b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33303b397e",
            _steps(_step(7, _ev_unk(1, "1b5b33303b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33303b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33303b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b33303b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b33303b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33305e",
            _steps(_step(5, _ev_unk(1, "1b5b33305e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b33305e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333040",
            _steps(_step(5, _ev_unk(1, "1b5b333040"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b333040"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333024",
            _steps(_step(5, _ev_unk(0, "1b5b333024"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b333024"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33317e",
            _steps(_step(5, _ev_key(1, 1114172, 0, "", 0, 0, False, "f17", "f17"))),
            _scan(5, _evlist(_ev_key(1, 1114172, 0, "", 0, 0, False, "f17", "f17"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33313b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114172, 1, "", 0, 0, False, "shift+f17", "shift+f17")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114172, 1, "", 0, 0, False, "shift+f17", "shift+f17")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33313b337e",
            _steps(
                _step(7, _ev_key(1, 1114172, 2, "", 0, 0, False, "alt+f17", "alt+f17"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114172, 2, "", 0, 0, False, "alt+f17", "alt+f17")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33313b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114172, 4, "", 0, 0, False, "ctrl+f17", "ctrl+f17")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114172, 4, "", 0, 0, False, "ctrl+f17", "ctrl+f17")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33313b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114172,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f17",
                        "ctrl+alt+shift+f17",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114172,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f17",
                        "ctrl+alt+shift+f17",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33313b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114172, 8, "", 0, 0, False, "meta+f17", "meta+f17")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114172, 8, "", 0, 0, False, "meta+f17", "meta+f17")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33313b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114172,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f17",
                        "ctrl+alt+shift+meta+f17",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114172,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f17",
                        "ctrl+alt+shift+meta+f17",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33315e",
            _steps(
                _step(
                    5, _ev_key(1, 1114172, 4, "", 0, 0, False, "ctrl+f17", "ctrl+f17")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114172, 4, "", 0, 0, False, "ctrl+f17", "ctrl+f17")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333140",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114172,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f17",
                        "ctrl+shift+f17",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114172,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f17",
                        "ctrl+shift+f17",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333124",
            _steps(
                _step(
                    5, _ev_key(1, 1114172, 1, "", 0, 0, False, "shift+f17", "shift+f17")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114172, 1, "", 0, 0, False, "shift+f17", "shift+f17")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33327e",
            _steps(_step(5, _ev_key(1, 1114173, 0, "", 0, 0, False, "f18", "f18"))),
            _scan(5, _evlist(_ev_key(1, 1114173, 0, "", 0, 0, False, "f18", "f18"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33323b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114173, 1, "", 0, 0, False, "shift+f18", "shift+f18")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114173, 1, "", 0, 0, False, "shift+f18", "shift+f18")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33323b337e",
            _steps(
                _step(7, _ev_key(1, 1114173, 2, "", 0, 0, False, "alt+f18", "alt+f18"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114173, 2, "", 0, 0, False, "alt+f18", "alt+f18")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33323b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114173, 4, "", 0, 0, False, "ctrl+f18", "ctrl+f18")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114173, 4, "", 0, 0, False, "ctrl+f18", "ctrl+f18")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33323b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114173,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f18",
                        "ctrl+alt+shift+f18",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114173,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f18",
                        "ctrl+alt+shift+f18",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33323b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114173, 8, "", 0, 0, False, "meta+f18", "meta+f18")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114173, 8, "", 0, 0, False, "meta+f18", "meta+f18")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33323b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114173,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f18",
                        "ctrl+alt+shift+meta+f18",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114173,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f18",
                        "ctrl+alt+shift+meta+f18",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33325e",
            _steps(
                _step(
                    5, _ev_key(1, 1114173, 4, "", 0, 0, False, "ctrl+f18", "ctrl+f18")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114173, 4, "", 0, 0, False, "ctrl+f18", "ctrl+f18")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333240",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114173,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f18",
                        "ctrl+shift+f18",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114173,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f18",
                        "ctrl+shift+f18",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333224",
            _steps(
                _step(
                    5, _ev_key(1, 1114173, 1, "", 0, 0, False, "shift+f18", "shift+f18")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114173, 1, "", 0, 0, False, "shift+f18", "shift+f18")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33337e",
            _steps(_step(5, _ev_key(1, 1114174, 0, "", 0, 0, False, "f19", "f19"))),
            _scan(5, _evlist(_ev_key(1, 1114174, 0, "", 0, 0, False, "f19", "f19"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33333b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114174, 1, "", 0, 0, False, "shift+f19", "shift+f19")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114174, 1, "", 0, 0, False, "shift+f19", "shift+f19")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33333b337e",
            _steps(
                _step(7, _ev_key(1, 1114174, 2, "", 0, 0, False, "alt+f19", "alt+f19"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114174, 2, "", 0, 0, False, "alt+f19", "alt+f19")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114174, 4, "", 0, 0, False, "ctrl+f19", "ctrl+f19")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114174, 4, "", 0, 0, False, "ctrl+f19", "ctrl+f19")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33333b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114174,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f19",
                        "ctrl+alt+shift+f19",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114174,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f19",
                        "ctrl+alt+shift+f19",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33333b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114174, 8, "", 0, 0, False, "meta+f19", "meta+f19")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114174, 8, "", 0, 0, False, "meta+f19", "meta+f19")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33333b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114174,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f19",
                        "ctrl+alt+shift+meta+f19",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114174,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f19",
                        "ctrl+alt+shift+meta+f19",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33335e",
            _steps(
                _step(
                    5, _ev_key(1, 1114174, 4, "", 0, 0, False, "ctrl+f19", "ctrl+f19")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114174, 4, "", 0, 0, False, "ctrl+f19", "ctrl+f19")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333340",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114174,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f19",
                        "ctrl+shift+f19",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114174,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f19",
                        "ctrl+shift+f19",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333324",
            _steps(
                _step(
                    5, _ev_key(1, 1114174, 1, "", 0, 0, False, "shift+f19", "shift+f19")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114174, 1, "", 0, 0, False, "shift+f19", "shift+f19")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33343b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114175, 1, "", 0, 0, False, "shift+f20", "shift+f20")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114175, 1, "", 0, 0, False, "shift+f20", "shift+f20")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33343b337e",
            _steps(
                _step(7, _ev_key(1, 1114175, 2, "", 0, 0, False, "alt+f20", "alt+f20"))
            ),
            _scan(
                7,
                _evlist(_ev_key(1, 1114175, 2, "", 0, 0, False, "alt+f20", "alt+f20")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33343b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114175, 4, "", 0, 0, False, "ctrl+f20", "ctrl+f20")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114175, 4, "", 0, 0, False, "ctrl+f20", "ctrl+f20")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33343b387e",
            _steps(
                _step(
                    7,
                    _ev_key(
                        1,
                        1114175,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f20",
                        "ctrl+alt+shift+f20",
                    ),
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(
                        1,
                        1114175,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+f20",
                        "ctrl+alt+shift+f20",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33343b397e",
            _steps(
                _step(
                    7, _ev_key(1, 1114175, 8, "", 0, 0, False, "meta+f20", "meta+f20")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114175, 8, "", 0, 0, False, "meta+f20", "meta+f20")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33343b31367e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1,
                        1114175,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f20",
                        "ctrl+alt+shift+meta+f20",
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1,
                        1114175,
                        15,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+meta+f20",
                        "ctrl+alt+shift+meta+f20",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33345e",
            _steps(
                _step(
                    5, _ev_key(1, 1114175, 4, "", 0, 0, False, "ctrl+f20", "ctrl+f20")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114175, 4, "", 0, 0, False, "ctrl+f20", "ctrl+f20")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333440",
            _steps(
                _step(
                    5,
                    _ev_key(
                        1,
                        1114175,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f20",
                        "ctrl+shift+f20",
                    ),
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(
                        1,
                        1114175,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+f20",
                        "ctrl+shift+f20",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333424",
            _steps(
                _step(
                    5, _ev_key(1, 1114175, 1, "", 0, 0, False, "shift+f20", "shift+f20")
                )
            ),
            _scan(
                5,
                _evlist(
                    _ev_key(1, 1114175, 1, "", 0, 0, False, "shift+f20", "shift+f20")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33357e",
            _steps(_step(5, _ev_unk(1, "1b5b33357e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b33357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33353b327e",
            _steps(_step(7, _ev_unk(1, "1b5b33353b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33353b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33353b337e",
            _steps(_step(7, _ev_unk(1, "1b5b33353b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33353b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33353b357e",
            _steps(_step(7, _ev_unk(1, "1b5b33353b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33353b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33353b387e",
            _steps(_step(7, _ev_unk(1, "1b5b33353b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33353b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33353b397e",
            _steps(_step(7, _ev_unk(1, "1b5b33353b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33353b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33353b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b33353b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b33353b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33355e",
            _steps(_step(5, _ev_unk(1, "1b5b33355e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b33355e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333540",
            _steps(_step(5, _ev_unk(1, "1b5b333540"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b333540"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333524",
            _steps(_step(5, _ev_unk(0, "1b5b333524"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b333524"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33367e",
            _steps(_step(5, _ev_unk(1, "1b5b33367e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b33367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33363b327e",
            _steps(_step(7, _ev_unk(1, "1b5b33363b327e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33363b327e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33363b337e",
            _steps(_step(7, _ev_unk(1, "1b5b33363b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33363b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33363b357e",
            _steps(_step(7, _ev_unk(1, "1b5b33363b357e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33363b357e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33363b387e",
            _steps(_step(7, _ev_unk(1, "1b5b33363b387e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33363b387e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33363b397e",
            _steps(_step(7, _ev_unk(1, "1b5b33363b397e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b33363b397e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33363b31367e",
            _steps(_step(8, _ev_unk(1, "1b5b33363b31367e"))),
            _scan(8, _evlist(_ev_unk(1, "1b5b33363b31367e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33365e",
            _steps(_step(5, _ev_unk(1, "1b5b33365e"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b33365e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333640",
            _steps(_step(5, _ev_unk(1, "1b5b333640"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b333640"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333624",
            _steps(_step(5, _ev_unk(0, "1b5b333624"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b333624"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b40",
            _steps(_step(3, _ev_unk(1, "1b5b40"))),
            _scan(3, _evlist(_ev_unk(1, "1b5b40"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b5e",
            _steps(_step(3, _ev_unk(1, "1b5b5e"))),
            _scan(3, _evlist(_ev_unk(1, "1b5b5e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b7e",
            _steps(_step(3, _ev_unk(1, "1b5b7e"))),
            _scan(3, _evlist(_ev_unk(1, "1b5b7e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3230307e",
            _steps(_step(6, _ev(7))),
            _scan(6, _evlist(_ev(7))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3230317e",
            _steps(_step(6, _ev(8))),
            _scan(6, _evlist(_ev_text(9, ""), _ev(8))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b353a317e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b353a327e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        1, 1114120, 4, "", 0, 0, True, "ctrl+delete", "ctrl+delete"
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(1, 1114120, 4, "", 0, 0, True, "ctrl+delete", "ctrl+delete")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b333b353a337e",
            _steps(
                _step(
                    8,
                    _ev_key(
                        2, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    ),
                )
            ),
            _scan(
                8,
                _evlist(
                    _ev_key(
                        2, 1114120, 4, "", 0, 0, False, "ctrl+delete", "ctrl+delete"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b353a3341",
            _steps(
                _step(8, _ev_key(2, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up"))
            ),
            _scan(
                8,
                _evlist(_ev_key(2, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b313a3250",
            _steps(_step(8, _ev_key(1, 1114156, 0, "", 0, 0, True, "f1", "f1"))),
            _scan(8, _evlist(_ev_key(1, 1114156, 0, "", 0, 0, True, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_ss3_cases() raises -> List[W13Case]:
    """decode/ss3_keys.json: SS3 cursor, function and keypad keys; 8-bit SS3."""
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "1b4f41",
            _steps(_step(3, _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(3, _evlist(_ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3241",
            _steps(
                _step(
                    4, _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114113, 1, "", 0, 0, False, "shift+up", "shift+up")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3341",
            _steps(
                _step(4, _ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114113, 2, "", 0, 0, False, "alt+up", "alt+up"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3541",
            _steps(
                _step(4, _ev_key(1, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3941",
            _steps(
                _step(4, _ev_key(1, 1114113, 8, "", 0, 0, False, "meta+up", "meta+up"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114113, 8, "", 0, 0, False, "meta+up", "meta+up")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f42",
            _steps(_step(3, _ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"))),
            _scan(3, _evlist(_ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3242",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114114, 1, "", 0, 0, False, "shift+down", "shift+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3342",
            _steps(
                _step(
                    4, _ev_key(1, 1114114, 2, "", 0, 0, False, "alt+down", "alt+down")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114114, 2, "", 0, 0, False, "alt+down", "alt+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3542",
            _steps(
                _step(
                    4, _ev_key(1, 1114114, 4, "", 0, 0, False, "ctrl+down", "ctrl+down")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114114, 4, "", 0, 0, False, "ctrl+down", "ctrl+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3942",
            _steps(
                _step(
                    4, _ev_key(1, 1114114, 8, "", 0, 0, False, "meta+down", "meta+down")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114114, 8, "", 0, 0, False, "meta+down", "meta+down")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f43",
            _steps(_step(3, _ev_key(1, 1114115, 0, "", 0, 0, False, "right", "right"))),
            _scan(
                3, _evlist(_ev_key(1, 1114115, 0, "", 0, 0, False, "right", "right"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3243",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114115, 1, "", 0, 0, False, "shift+right", "shift+right"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3343",
            _steps(
                _step(
                    4, _ev_key(1, 1114115, 2, "", 0, 0, False, "alt+right", "alt+right")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114115, 2, "", 0, 0, False, "alt+right", "alt+right")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3543",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114115, 4, "", 0, 0, False, "ctrl+right", "ctrl+right"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114115, 4, "", 0, 0, False, "ctrl+right", "ctrl+right")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3943",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114115, 8, "", 0, 0, False, "meta+right", "meta+right"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114115, 8, "", 0, 0, False, "meta+right", "meta+right")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f44",
            _steps(_step(3, _ev_key(1, 1114116, 0, "", 0, 0, False, "left", "left"))),
            _scan(3, _evlist(_ev_key(1, 1114116, 0, "", 0, 0, False, "left", "left"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3244",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114116, 1, "", 0, 0, False, "shift+left", "shift+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3344",
            _steps(
                _step(
                    4, _ev_key(1, 1114116, 2, "", 0, 0, False, "alt+left", "alt+left")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114116, 2, "", 0, 0, False, "alt+left", "alt+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3544",
            _steps(
                _step(
                    4, _ev_key(1, 1114116, 4, "", 0, 0, False, "ctrl+left", "ctrl+left")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114116, 4, "", 0, 0, False, "ctrl+left", "ctrl+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3944",
            _steps(
                _step(
                    4, _ev_key(1, 1114116, 8, "", 0, 0, False, "meta+left", "meta+left")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114116, 8, "", 0, 0, False, "meta+left", "meta+left")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f45",
            _steps(_step(3, _ev_key(1, 1114117, 0, "", 0, 0, False, "begin", "begin"))),
            _scan(
                3, _evlist(_ev_key(1, 1114117, 0, "", 0, 0, False, "begin", "begin"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3245",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114117, 1, "", 0, 0, False, "shift+begin", "shift+begin"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114117, 1, "", 0, 0, False, "shift+begin", "shift+begin"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3345",
            _steps(
                _step(
                    4, _ev_key(1, 1114117, 2, "", 0, 0, False, "alt+begin", "alt+begin")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114117, 2, "", 0, 0, False, "alt+begin", "alt+begin")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3545",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114117, 4, "", 0, 0, False, "ctrl+begin", "ctrl+begin"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114117, 4, "", 0, 0, False, "ctrl+begin", "ctrl+begin")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3945",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114117, 8, "", 0, 0, False, "meta+begin", "meta+begin"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114117, 8, "", 0, 0, False, "meta+begin", "meta+begin")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f46",
            _steps(_step(3, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(3, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3246",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 1, "", 0, 0, False, "shift+end", "shift+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3346",
            _steps(
                _step(4, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3546",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 4, "", 0, 0, False, "ctrl+end", "ctrl+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3946",
            _steps(
                _step(
                    4, _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114125, 8, "", 0, 0, False, "meta+end", "meta+end")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f48",
            _steps(_step(3, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(3, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3248",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 1, "", 0, 0, False, "shift+home", "shift+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3348",
            _steps(
                _step(
                    4, _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 2, "", 0, 0, False, "alt+home", "alt+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3548",
            _steps(
                _step(
                    4, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3948",
            _steps(
                _step(
                    4, _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114124, 8, "", 0, 0, False, "meta+home", "meta+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f50",
            _steps(_step(3, _ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(3, _evlist(_ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3350",
            _steps(
                _step(4, _ev_key(1, 1114156, 2, "", 0, 0, False, "alt+f1", "alt+f1"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114156, 2, "", 0, 0, False, "alt+f1", "alt+f1"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3550",
            _steps(
                _step(4, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3950",
            _steps(
                _step(4, _ev_key(1, 1114156, 8, "", 0, 0, False, "meta+f1", "meta+f1"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114156, 8, "", 0, 0, False, "meta+f1", "meta+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f51",
            _steps(_step(3, _ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(3, _evlist(_ev_key(1, 1114157, 0, "", 0, 0, False, "f2", "f2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3251",
            _steps(
                _step(
                    4, _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114157, 1, "", 0, 0, False, "shift+f2", "shift+f2")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3351",
            _steps(
                _step(4, _ev_key(1, 1114157, 2, "", 0, 0, False, "alt+f2", "alt+f2"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114157, 2, "", 0, 0, False, "alt+f2", "alt+f2"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3551",
            _steps(
                _step(4, _ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114157, 4, "", 0, 0, False, "ctrl+f2", "ctrl+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3951",
            _steps(
                _step(4, _ev_key(1, 1114157, 8, "", 0, 0, False, "meta+f2", "meta+f2"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114157, 8, "", 0, 0, False, "meta+f2", "meta+f2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f52",
            _steps(_step(3, _ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"))),
            _scan(3, _evlist(_ev_key(1, 1114158, 0, "", 0, 0, False, "f3", "f3"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3252",
            _steps(
                _step(
                    4, _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3352",
            _steps(
                _step(4, _ev_key(1, 1114158, 2, "", 0, 0, False, "alt+f3", "alt+f3"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114158, 2, "", 0, 0, False, "alt+f3", "alt+f3"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3552",
            _steps(
                _step(4, _ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114158, 4, "", 0, 0, False, "ctrl+f3", "ctrl+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3952",
            _steps(
                _step(4, _ev_key(1, 1114158, 8, "", 0, 0, False, "meta+f3", "meta+f3"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114158, 8, "", 0, 0, False, "meta+f3", "meta+f3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f53",
            _steps(_step(3, _ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(3, _evlist(_ev_key(1, 1114159, 0, "", 0, 0, False, "f4", "f4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3253",
            _steps(
                _step(
                    4, _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114159, 1, "", 0, 0, False, "shift+f4", "shift+f4")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3353",
            _steps(
                _step(4, _ev_key(1, 1114159, 2, "", 0, 0, False, "alt+f4", "alt+f4"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114159, 2, "", 0, 0, False, "alt+f4", "alt+f4"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3553",
            _steps(
                _step(4, _ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114159, 4, "", 0, 0, False, "ctrl+f4", "ctrl+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3953",
            _steps(
                _step(4, _ev_key(1, 1114159, 8, "", 0, 0, False, "meta+f4", "meta+f4"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114159, 8, "", 0, 0, False, "meta+f4", "meta+f4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f4d",
            _steps(_step(3, _ev_key(1, 1114126, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(
                3, _evlist(_ev_key(1, 1114126, 0, "", 0, 0, False, "enter", "enter"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f324d",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114126, 1, "", 0, 0, False, "shift+enter", "shift+enter"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114126, 1, "", 0, 0, False, "shift+enter", "shift+enter"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f334d",
            _steps(
                _step(
                    4, _ev_key(1, 1114126, 2, "", 0, 0, False, "alt+enter", "alt+enter")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114126, 2, "", 0, 0, False, "alt+enter", "alt+enter")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f354d",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114126, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114126, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f394d",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114126, 8, "", 0, 0, False, "meta+enter", "meta+enter"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114126, 8, "", 0, 0, False, "meta+enter", "meta+enter")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f58",
            _steps(_step(3, _ev_key(1, 1114127, 0, "", 0, 0, False, "equal", "equal"))),
            _scan(
                3, _evlist(_ev_key(1, 1114127, 0, "", 0, 0, False, "equal", "equal"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3258",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114127, 1, "", 0, 0, False, "shift+equal", "shift+equal"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114127, 1, "", 0, 0, False, "shift+equal", "shift+equal"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3358",
            _steps(
                _step(
                    4, _ev_key(1, 1114127, 2, "", 0, 0, False, "alt+equal", "alt+equal")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114127, 2, "", 0, 0, False, "alt+equal", "alt+equal")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3558",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114127, 4, "", 0, 0, False, "ctrl+equal", "ctrl+equal"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114127, 4, "", 0, 0, False, "ctrl+equal", "ctrl+equal")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3958",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114127, 8, "", 0, 0, False, "meta+equal", "meta+equal"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114127, 8, "", 0, 0, False, "meta+equal", "meta+equal")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f6a",
            _steps(_step(3, _ev_key(1, 1114128, 0, "", 0, 0, False, "mul", "mul"))),
            _scan(3, _evlist(_ev_key(1, 1114128, 0, "", 0, 0, False, "mul", "mul"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f326a",
            _steps(
                _step(
                    4, _ev_key(1, 1114128, 1, "", 0, 0, False, "shift+mul", "shift+mul")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114128, 1, "", 0, 0, False, "shift+mul", "shift+mul")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f336a",
            _steps(
                _step(4, _ev_key(1, 1114128, 2, "", 0, 0, False, "alt+mul", "alt+mul"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114128, 2, "", 0, 0, False, "alt+mul", "alt+mul")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f356a",
            _steps(
                _step(
                    4, _ev_key(1, 1114128, 4, "", 0, 0, False, "ctrl+mul", "ctrl+mul")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114128, 4, "", 0, 0, False, "ctrl+mul", "ctrl+mul")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f396a",
            _steps(
                _step(
                    4, _ev_key(1, 1114128, 8, "", 0, 0, False, "meta+mul", "meta+mul")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114128, 8, "", 0, 0, False, "meta+mul", "meta+mul")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f6b",
            _steps(_step(3, _ev_key(1, 1114129, 0, "", 0, 0, False, "plus", "plus"))),
            _scan(3, _evlist(_ev_key(1, 1114129, 0, "", 0, 0, False, "plus", "plus"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f326b",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114129, 1, "", 0, 0, False, "shift+plus", "shift+plus"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114129, 1, "", 0, 0, False, "shift+plus", "shift+plus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f336b",
            _steps(
                _step(
                    4, _ev_key(1, 1114129, 2, "", 0, 0, False, "alt+plus", "alt+plus")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114129, 2, "", 0, 0, False, "alt+plus", "alt+plus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f356b",
            _steps(
                _step(
                    4, _ev_key(1, 1114129, 4, "", 0, 0, False, "ctrl+plus", "ctrl+plus")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114129, 4, "", 0, 0, False, "ctrl+plus", "ctrl+plus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f396b",
            _steps(
                _step(
                    4, _ev_key(1, 1114129, 8, "", 0, 0, False, "meta+plus", "meta+plus")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114129, 8, "", 0, 0, False, "meta+plus", "meta+plus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f6c",
            _steps(_step(3, _ev_key(1, 1114130, 0, "", 0, 0, False, "comma", "comma"))),
            _scan(
                3, _evlist(_ev_key(1, 1114130, 0, "", 0, 0, False, "comma", "comma"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f326c",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114130, 1, "", 0, 0, False, "shift+comma", "shift+comma"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114130, 1, "", 0, 0, False, "shift+comma", "shift+comma"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f336c",
            _steps(
                _step(
                    4, _ev_key(1, 1114130, 2, "", 0, 0, False, "alt+comma", "alt+comma")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114130, 2, "", 0, 0, False, "alt+comma", "alt+comma")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f356c",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114130, 4, "", 0, 0, False, "ctrl+comma", "ctrl+comma"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114130, 4, "", 0, 0, False, "ctrl+comma", "ctrl+comma")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f396c",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114130, 8, "", 0, 0, False, "meta+comma", "meta+comma"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114130, 8, "", 0, 0, False, "meta+comma", "meta+comma")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f6d",
            _steps(_step(3, _ev_key(1, 1114131, 0, "", 0, 0, False, "minus", "minus"))),
            _scan(
                3, _evlist(_ev_key(1, 1114131, 0, "", 0, 0, False, "minus", "minus"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f326d",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114131, 1, "", 0, 0, False, "shift+minus", "shift+minus"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114131, 1, "", 0, 0, False, "shift+minus", "shift+minus"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f336d",
            _steps(
                _step(
                    4, _ev_key(1, 1114131, 2, "", 0, 0, False, "alt+minus", "alt+minus")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114131, 2, "", 0, 0, False, "alt+minus", "alt+minus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f356d",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114131, 4, "", 0, 0, False, "ctrl+minus", "ctrl+minus"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114131, 4, "", 0, 0, False, "ctrl+minus", "ctrl+minus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f396d",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114131, 8, "", 0, 0, False, "meta+minus", "meta+minus"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114131, 8, "", 0, 0, False, "meta+minus", "meta+minus")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f6e",
            _steps(
                _step(3, _ev_key(1, 1114132, 0, "", 0, 0, False, "period", "period"))
            ),
            _scan(
                3, _evlist(_ev_key(1, 1114132, 0, "", 0, 0, False, "period", "period"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f326e",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114132, 1, "", 0, 0, False, "shift+period", "shift+period"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114132, 1, "", 0, 0, False, "shift+period", "shift+period"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f336e",
            _steps(
                _step(
                    4,
                    _ev_key(1, 1114132, 2, "", 0, 0, False, "alt+period", "alt+period"),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114132, 2, "", 0, 0, False, "alt+period", "alt+period")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f356e",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114132, 4, "", 0, 0, False, "ctrl+period", "ctrl+period"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114132, 4, "", 0, 0, False, "ctrl+period", "ctrl+period"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f396e",
            _steps(
                _step(
                    4,
                    _ev_key(
                        1, 1114132, 8, "", 0, 0, False, "meta+period", "meta+period"
                    ),
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(
                        1, 1114132, 8, "", 0, 0, False, "meta+period", "meta+period"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f6f",
            _steps(_step(3, _ev_key(1, 1114133, 0, "", 0, 0, False, "div", "div"))),
            _scan(3, _evlist(_ev_key(1, 1114133, 0, "", 0, 0, False, "div", "div"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f326f",
            _steps(
                _step(
                    4, _ev_key(1, 1114133, 1, "", 0, 0, False, "shift+div", "shift+div")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114133, 1, "", 0, 0, False, "shift+div", "shift+div")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f336f",
            _steps(
                _step(4, _ev_key(1, 1114133, 2, "", 0, 0, False, "alt+div", "alt+div"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114133, 2, "", 0, 0, False, "alt+div", "alt+div")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f356f",
            _steps(
                _step(
                    4, _ev_key(1, 1114133, 4, "", 0, 0, False, "ctrl+div", "ctrl+div")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114133, 4, "", 0, 0, False, "ctrl+div", "ctrl+div")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f396f",
            _steps(
                _step(
                    4, _ev_key(1, 1114133, 8, "", 0, 0, False, "meta+div", "meta+div")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114133, 8, "", 0, 0, False, "meta+div", "meta+div")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f70",
            _steps(_step(3, _ev_key(1, 1114134, 0, "", 0, 0, False, "0", "0"))),
            _scan(3, _evlist(_ev_key(1, 1114134, 0, "", 0, 0, False, "0", "0"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3270",
            _steps(
                _step(4, _ev_key(1, 1114134, 1, "", 0, 0, False, "shift+0", "shift+0"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114134, 1, "", 0, 0, False, "shift+0", "shift+0")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3370",
            _steps(_step(4, _ev_key(1, 1114134, 2, "", 0, 0, False, "alt+0", "alt+0"))),
            _scan(
                4, _evlist(_ev_key(1, 1114134, 2, "", 0, 0, False, "alt+0", "alt+0"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3570",
            _steps(
                _step(4, _ev_key(1, 1114134, 4, "", 0, 0, False, "ctrl+0", "ctrl+0"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114134, 4, "", 0, 0, False, "ctrl+0", "ctrl+0"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3970",
            _steps(
                _step(4, _ev_key(1, 1114134, 8, "", 0, 0, False, "meta+0", "meta+0"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114134, 8, "", 0, 0, False, "meta+0", "meta+0"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f71",
            _steps(_step(3, _ev_key(1, 1114135, 0, "", 0, 0, False, "1", "1"))),
            _scan(3, _evlist(_ev_key(1, 1114135, 0, "", 0, 0, False, "1", "1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3271",
            _steps(
                _step(4, _ev_key(1, 1114135, 1, "", 0, 0, False, "shift+1", "shift+1"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114135, 1, "", 0, 0, False, "shift+1", "shift+1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3371",
            _steps(_step(4, _ev_key(1, 1114135, 2, "", 0, 0, False, "alt+1", "alt+1"))),
            _scan(
                4, _evlist(_ev_key(1, 1114135, 2, "", 0, 0, False, "alt+1", "alt+1"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3571",
            _steps(
                _step(4, _ev_key(1, 1114135, 4, "", 0, 0, False, "ctrl+1", "ctrl+1"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114135, 4, "", 0, 0, False, "ctrl+1", "ctrl+1"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3971",
            _steps(
                _step(4, _ev_key(1, 1114135, 8, "", 0, 0, False, "meta+1", "meta+1"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114135, 8, "", 0, 0, False, "meta+1", "meta+1"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f72",
            _steps(_step(3, _ev_key(1, 1114136, 0, "", 0, 0, False, "2", "2"))),
            _scan(3, _evlist(_ev_key(1, 1114136, 0, "", 0, 0, False, "2", "2"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3272",
            _steps(
                _step(4, _ev_key(1, 1114136, 1, "", 0, 0, False, "shift+2", "shift+2"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114136, 1, "", 0, 0, False, "shift+2", "shift+2")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3372",
            _steps(_step(4, _ev_key(1, 1114136, 2, "", 0, 0, False, "alt+2", "alt+2"))),
            _scan(
                4, _evlist(_ev_key(1, 1114136, 2, "", 0, 0, False, "alt+2", "alt+2"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3572",
            _steps(
                _step(4, _ev_key(1, 1114136, 4, "", 0, 0, False, "ctrl+2", "ctrl+2"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114136, 4, "", 0, 0, False, "ctrl+2", "ctrl+2"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3972",
            _steps(
                _step(4, _ev_key(1, 1114136, 8, "", 0, 0, False, "meta+2", "meta+2"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114136, 8, "", 0, 0, False, "meta+2", "meta+2"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f73",
            _steps(_step(3, _ev_key(1, 1114137, 0, "", 0, 0, False, "3", "3"))),
            _scan(3, _evlist(_ev_key(1, 1114137, 0, "", 0, 0, False, "3", "3"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3273",
            _steps(
                _step(4, _ev_key(1, 1114137, 1, "", 0, 0, False, "shift+3", "shift+3"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114137, 1, "", 0, 0, False, "shift+3", "shift+3")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3373",
            _steps(_step(4, _ev_key(1, 1114137, 2, "", 0, 0, False, "alt+3", "alt+3"))),
            _scan(
                4, _evlist(_ev_key(1, 1114137, 2, "", 0, 0, False, "alt+3", "alt+3"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3573",
            _steps(
                _step(4, _ev_key(1, 1114137, 4, "", 0, 0, False, "ctrl+3", "ctrl+3"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114137, 4, "", 0, 0, False, "ctrl+3", "ctrl+3"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3973",
            _steps(
                _step(4, _ev_key(1, 1114137, 8, "", 0, 0, False, "meta+3", "meta+3"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114137, 8, "", 0, 0, False, "meta+3", "meta+3"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f74",
            _steps(_step(3, _ev_key(1, 1114138, 0, "", 0, 0, False, "4", "4"))),
            _scan(3, _evlist(_ev_key(1, 1114138, 0, "", 0, 0, False, "4", "4"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3274",
            _steps(
                _step(4, _ev_key(1, 1114138, 1, "", 0, 0, False, "shift+4", "shift+4"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114138, 1, "", 0, 0, False, "shift+4", "shift+4")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3374",
            _steps(_step(4, _ev_key(1, 1114138, 2, "", 0, 0, False, "alt+4", "alt+4"))),
            _scan(
                4, _evlist(_ev_key(1, 1114138, 2, "", 0, 0, False, "alt+4", "alt+4"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3574",
            _steps(
                _step(4, _ev_key(1, 1114138, 4, "", 0, 0, False, "ctrl+4", "ctrl+4"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114138, 4, "", 0, 0, False, "ctrl+4", "ctrl+4"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3974",
            _steps(
                _step(4, _ev_key(1, 1114138, 8, "", 0, 0, False, "meta+4", "meta+4"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114138, 8, "", 0, 0, False, "meta+4", "meta+4"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f75",
            _steps(_step(3, _ev_key(1, 1114139, 0, "", 0, 0, False, "5", "5"))),
            _scan(3, _evlist(_ev_key(1, 1114139, 0, "", 0, 0, False, "5", "5"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3275",
            _steps(
                _step(4, _ev_key(1, 1114139, 1, "", 0, 0, False, "shift+5", "shift+5"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114139, 1, "", 0, 0, False, "shift+5", "shift+5")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3375",
            _steps(_step(4, _ev_key(1, 1114139, 2, "", 0, 0, False, "alt+5", "alt+5"))),
            _scan(
                4, _evlist(_ev_key(1, 1114139, 2, "", 0, 0, False, "alt+5", "alt+5"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3575",
            _steps(
                _step(4, _ev_key(1, 1114139, 4, "", 0, 0, False, "ctrl+5", "ctrl+5"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114139, 4, "", 0, 0, False, "ctrl+5", "ctrl+5"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3975",
            _steps(
                _step(4, _ev_key(1, 1114139, 8, "", 0, 0, False, "meta+5", "meta+5"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114139, 8, "", 0, 0, False, "meta+5", "meta+5"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f76",
            _steps(_step(3, _ev_key(1, 1114140, 0, "", 0, 0, False, "6", "6"))),
            _scan(3, _evlist(_ev_key(1, 1114140, 0, "", 0, 0, False, "6", "6"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3276",
            _steps(
                _step(4, _ev_key(1, 1114140, 1, "", 0, 0, False, "shift+6", "shift+6"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114140, 1, "", 0, 0, False, "shift+6", "shift+6")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3376",
            _steps(_step(4, _ev_key(1, 1114140, 2, "", 0, 0, False, "alt+6", "alt+6"))),
            _scan(
                4, _evlist(_ev_key(1, 1114140, 2, "", 0, 0, False, "alt+6", "alt+6"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3576",
            _steps(
                _step(4, _ev_key(1, 1114140, 4, "", 0, 0, False, "ctrl+6", "ctrl+6"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114140, 4, "", 0, 0, False, "ctrl+6", "ctrl+6"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3976",
            _steps(
                _step(4, _ev_key(1, 1114140, 8, "", 0, 0, False, "meta+6", "meta+6"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114140, 8, "", 0, 0, False, "meta+6", "meta+6"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f77",
            _steps(_step(3, _ev_key(1, 1114141, 0, "", 0, 0, False, "7", "7"))),
            _scan(3, _evlist(_ev_key(1, 1114141, 0, "", 0, 0, False, "7", "7"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3277",
            _steps(
                _step(4, _ev_key(1, 1114141, 1, "", 0, 0, False, "shift+7", "shift+7"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114141, 1, "", 0, 0, False, "shift+7", "shift+7")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3377",
            _steps(_step(4, _ev_key(1, 1114141, 2, "", 0, 0, False, "alt+7", "alt+7"))),
            _scan(
                4, _evlist(_ev_key(1, 1114141, 2, "", 0, 0, False, "alt+7", "alt+7"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3577",
            _steps(
                _step(4, _ev_key(1, 1114141, 4, "", 0, 0, False, "ctrl+7", "ctrl+7"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114141, 4, "", 0, 0, False, "ctrl+7", "ctrl+7"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3977",
            _steps(
                _step(4, _ev_key(1, 1114141, 8, "", 0, 0, False, "meta+7", "meta+7"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114141, 8, "", 0, 0, False, "meta+7", "meta+7"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f78",
            _steps(_step(3, _ev_key(1, 1114142, 0, "", 0, 0, False, "8", "8"))),
            _scan(3, _evlist(_ev_key(1, 1114142, 0, "", 0, 0, False, "8", "8"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3278",
            _steps(
                _step(4, _ev_key(1, 1114142, 1, "", 0, 0, False, "shift+8", "shift+8"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114142, 1, "", 0, 0, False, "shift+8", "shift+8")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3378",
            _steps(_step(4, _ev_key(1, 1114142, 2, "", 0, 0, False, "alt+8", "alt+8"))),
            _scan(
                4, _evlist(_ev_key(1, 1114142, 2, "", 0, 0, False, "alt+8", "alt+8"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3578",
            _steps(
                _step(4, _ev_key(1, 1114142, 4, "", 0, 0, False, "ctrl+8", "ctrl+8"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114142, 4, "", 0, 0, False, "ctrl+8", "ctrl+8"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3978",
            _steps(
                _step(4, _ev_key(1, 1114142, 8, "", 0, 0, False, "meta+8", "meta+8"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114142, 8, "", 0, 0, False, "meta+8", "meta+8"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f79",
            _steps(_step(3, _ev_key(1, 1114143, 0, "", 0, 0, False, "9", "9"))),
            _scan(3, _evlist(_ev_key(1, 1114143, 0, "", 0, 0, False, "9", "9"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3279",
            _steps(
                _step(4, _ev_key(1, 1114143, 1, "", 0, 0, False, "shift+9", "shift+9"))
            ),
            _scan(
                4,
                _evlist(_ev_key(1, 1114143, 1, "", 0, 0, False, "shift+9", "shift+9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3379",
            _steps(_step(4, _ev_key(1, 1114143, 2, "", 0, 0, False, "alt+9", "alt+9"))),
            _scan(
                4, _evlist(_ev_key(1, 1114143, 2, "", 0, 0, False, "alt+9", "alt+9"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3579",
            _steps(
                _step(4, _ev_key(1, 1114143, 4, "", 0, 0, False, "ctrl+9", "ctrl+9"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114143, 4, "", 0, 0, False, "ctrl+9", "ctrl+9"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3979",
            _steps(
                _step(4, _ev_key(1, 1114143, 8, "", 0, 0, False, "meta+9", "meta+9"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114143, 8, "", 0, 0, False, "meta+9", "meta+9"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f7a",
            _steps(_step(3, _ev_unk(2, "1b4f7a"))),
            _scan(3, _evlist(_ev_unk(2, "1b4f7a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f327a",
            _steps(_step(4, _ev_unk(2, "1b4f327a"))),
            _scan(4, _evlist(_ev_unk(2, "1b4f327a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f337a",
            _steps(_step(4, _ev_unk(2, "1b4f337a"))),
            _scan(4, _evlist(_ev_unk(2, "1b4f337a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f357a",
            _steps(_step(4, _ev_unk(2, "1b4f357a"))),
            _scan(4, _evlist(_ev_unk(2, "1b4f357a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f397a",
            _steps(_step(4, _ev_unk(2, "1b4f397a"))),
            _scan(4, _evlist(_ev_unk(2, "1b4f397a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f7a",
            _steps(_step(3, _ev_unk(2, "1b4f7a"))),
            _scan(3, _evlist(_ev_unk(2, "1b4f7a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f",
            _steps(
                _step(
                    2, _ev_key(1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8f41",
            _steps(_step(2, _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(2, _evlist(_ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "8f50",
            _steps(_step(2, _ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(2, _evlist(_ev_key(1, 1114156, 0, "", 0, 0, False, "f1", "f1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_modify_other_keys_cases() raises -> List[W13Case]:
    """decode/modify_other_keys.json: xterm modifyOtherKeys and XTQMODKEYS replies."""
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "1b5b32373b313b387e",
            _steps(
                _step(9, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                9,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b387e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1, 127, 1, "", 0, 0, False, "shift+backspace", "shift+backspace"
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1, 127, 1, "", 0, 0, False, "shift+backspace", "shift+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b387e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b387e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b387e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1,
                        127,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+backspace",
                        "ctrl+shift+backspace",
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1,
                        127,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+backspace",
                        "ctrl+shift+backspace",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b387e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1,
                        127,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+backspace",
                        "ctrl+alt+shift+backspace",
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1,
                        127,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+backspace",
                        "ctrl+alt+shift+backspace",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b397e",
            _steps(_step(9, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(9, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b397e",
            _steps(
                _step(9, _ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(
                9, _evlist(_ev_key(1, 9, 1, "", 0, 0, False, "shift+tab", "shift+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b397e",
            _steps(_step(9, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(9, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b397e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1, 9, 5, "", 0, 0, False, "ctrl+shift+tab", "ctrl+shift+tab"
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1, 9, 5, "", 0, 0, False, "ctrl+shift+tab", "ctrl+shift+tab"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b397e",
            _steps(
                _step(
                    9,
                    _ev_key(
                        1,
                        9,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+tab",
                        "ctrl+alt+shift+tab",
                    ),
                )
            ),
            _scan(
                9,
                _evlist(
                    _ev_key(
                        1,
                        9,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+tab",
                        "ctrl+alt+shift+tab",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b31337e",
            _steps(_step(10, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(10, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 1, "", 0, 0, False, "shift+enter", "shift+enter")
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(1, 13, 1, "", 0, 0, False, "shift+enter", "shift+enter")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b31337e",
            _steps(
                _step(10, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b31337e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        13,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+enter",
                        "ctrl+shift+enter",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        13,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+enter",
                        "ctrl+shift+enter",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b31337e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        13,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+enter",
                        "ctrl+alt+shift+enter",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        13,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+enter",
                        "ctrl+alt+shift+enter",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b32377e",
            _steps(_step(10, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(10, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b32377e",
            _steps(
                _step(10, _ev_key(1, 27, 1, "", 0, 0, False, "shift+esc", "shift+esc"))
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 27, 1, "", 0, 0, False, "shift+esc", "shift+esc")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b32377e",
            _steps(_step(10, _ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))),
            _scan(
                10, _evlist(_ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b32377e",
            _steps(
                _step(10, _ev_key(1, 27, 4, "", 0, 0, False, "ctrl+esc", "ctrl+esc"))
            ),
            _scan(
                10, _evlist(_ev_key(1, 27, 4, "", 0, 0, False, "ctrl+esc", "ctrl+esc"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b32377e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1, 27, 5, "", 0, 0, False, "ctrl+shift+esc", "ctrl+shift+esc"
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1, 27, 5, "", 0, 0, False, "ctrl+shift+esc", "ctrl+shift+esc"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b32377e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        27,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+esc",
                        "ctrl+alt+shift+esc",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        27,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+esc",
                        "ctrl+alt+shift+esc",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b33327e",
            _steps(_step(10, _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"))),
            _scan(10, _evlist(_ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b33327e",
            _steps(
                _step(
                    10,
                    _ev_key(1, 32, 1, " ", 0, 0, False, "shift+space", "shift+space"),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(1, 32, 1, " ", 0, 0, False, "shift+space", "shift+space")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b33327e",
            _steps(
                _step(10, _ev_key(1, 32, 2, "", 0, 0, False, "alt+space", "alt+space"))
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 32, 2, "", 0, 0, False, "alt+space", "alt+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b33327e",
            _steps(
                _step(
                    10, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b33327e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        32,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+space",
                        "ctrl+shift+space",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        32,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+space",
                        "ctrl+shift+space",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b33327e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        32,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+space",
                        "ctrl+alt+shift+space",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        32,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+space",
                        "ctrl+alt+shift+space",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b39377e",
            _steps(_step(10, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"))),
            _scan(10, _evlist(_ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b39377e",
            _steps(_step(10, _ev_key(1, 97, 1, "a", 0, 0, False, "a", "shift+a"))),
            _scan(10, _evlist(_ev_key(1, 97, 1, "a", 0, 0, False, "a", "shift+a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b39377e",
            _steps(_step(10, _ev_key(1, 97, 2, "", 0, 0, False, "alt+a", "alt+a"))),
            _scan(10, _evlist(_ev_key(1, 97, 2, "", 0, 0, False, "alt+a", "alt+a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b39377e",
            _steps(_step(10, _ev_key(1, 97, 4, "", 0, 0, False, "ctrl+a", "ctrl+a"))),
            _scan(10, _evlist(_ev_key(1, 97, 4, "", 0, 0, False, "ctrl+a", "ctrl+a"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b39377e",
            _steps(
                _step(
                    10,
                    _ev_key(1, 97, 5, "", 0, 0, False, "ctrl+shift+a", "ctrl+shift+a"),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(1, 97, 5, "", 0, 0, False, "ctrl+shift+a", "ctrl+shift+a")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b39377e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        97,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+a",
                        "ctrl+alt+shift+a",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        97,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+a",
                        "ctrl+alt+shift+a",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b36357e",
            _steps(_step(10, _ev_key(1, 65, 0, "A", 0, 0, False, "A", "A"))),
            _scan(10, _evlist(_ev_key(1, 65, 0, "A", 0, 0, False, "A", "A"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b36357e",
            _steps(_step(10, _ev_key(1, 65, 1, "A", 0, 0, False, "A", "shift+A"))),
            _scan(10, _evlist(_ev_key(1, 65, 1, "A", 0, 0, False, "A", "shift+A"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b36357e",
            _steps(_step(10, _ev_key(1, 65, 2, "", 0, 0, False, "alt+A", "alt+A"))),
            _scan(10, _evlist(_ev_key(1, 65, 2, "", 0, 0, False, "alt+A", "alt+A"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b36357e",
            _steps(_step(10, _ev_key(1, 65, 4, "", 0, 0, False, "ctrl+A", "ctrl+A"))),
            _scan(10, _evlist(_ev_key(1, 65, 4, "", 0, 0, False, "ctrl+A", "ctrl+A"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b36357e",
            _steps(
                _step(
                    10,
                    _ev_key(1, 65, 5, "", 0, 0, False, "ctrl+shift+A", "ctrl+shift+A"),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(1, 65, 5, "", 0, 0, False, "ctrl+shift+A", "ctrl+shift+A")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b36357e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        65,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+A",
                        "ctrl+alt+shift+A",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        65,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+A",
                        "ctrl+alt+shift+A",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b34397e",
            _steps(_step(10, _ev_key(1, 49, 0, "1", 0, 0, False, "1", "1"))),
            _scan(10, _evlist(_ev_key(1, 49, 0, "1", 0, 0, False, "1", "1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b34397e",
            _steps(_step(10, _ev_key(1, 49, 1, "1", 0, 0, False, "1", "shift+1"))),
            _scan(10, _evlist(_ev_key(1, 49, 1, "1", 0, 0, False, "1", "shift+1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b34397e",
            _steps(_step(10, _ev_key(1, 49, 2, "", 0, 0, False, "alt+1", "alt+1"))),
            _scan(10, _evlist(_ev_key(1, 49, 2, "", 0, 0, False, "alt+1", "alt+1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b34397e",
            _steps(_step(10, _ev_key(1, 49, 4, "", 0, 0, False, "ctrl+1", "ctrl+1"))),
            _scan(10, _evlist(_ev_key(1, 49, 4, "", 0, 0, False, "ctrl+1", "ctrl+1"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b34397e",
            _steps(
                _step(
                    10,
                    _ev_key(1, 49, 5, "", 0, 0, False, "ctrl+shift+1", "ctrl+shift+1"),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(1, 49, 5, "", 0, 0, False, "ctrl+shift+1", "ctrl+shift+1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b34397e",
            _steps(
                _step(
                    10,
                    _ev_key(
                        1,
                        49,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+1",
                        "ctrl+alt+shift+1",
                    ),
                )
            ),
            _scan(
                10,
                _evlist(
                    _ev_key(
                        1,
                        49,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+1",
                        "ctrl+alt+shift+1",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b3132377e",
            _steps(
                _step(11, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                11,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 1, "", 0, 0, False, "shift+backspace", "shift+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 1, "", 0, 0, False, "shift+backspace", "shift+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1,
                        127,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+backspace",
                        "ctrl+shift+backspace",
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1,
                        127,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+backspace",
                        "ctrl+shift+backspace",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1,
                        127,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+backspace",
                        "ctrl+alt+shift+backspace",
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1,
                        127,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+backspace",
                        "ctrl+alt+shift+backspace",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b313b3233337e",
            _steps(
                _step(11, _ev_key(1, 233, 0, "\u00e9", 0, 0, False, "\u00e9", "\u00e9"))
            ),
            _scan(
                11,
                _evlist(_ev_key(1, 233, 0, "\u00e9", 0, 0, False, "\u00e9", "\u00e9")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b323b3233337e",
            _steps(
                _step(
                    11,
                    _ev_key(1, 233, 1, "\u00e9", 0, 0, False, "\u00e9", "shift+\u00e9"),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(1, 233, 1, "\u00e9", 0, 0, False, "\u00e9", "shift+\u00e9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b333b3233337e",
            _steps(
                _step(
                    11, _ev_key(1, 233, 2, "", 0, 0, False, "alt+\u00e9", "alt+\u00e9")
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(1, 233, 2, "", 0, 0, False, "alt+\u00e9", "alt+\u00e9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b3233337e",
            _steps(
                _step(
                    11,
                    _ev_key(1, 233, 4, "", 0, 0, False, "ctrl+\u00e9", "ctrl+\u00e9"),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(1, 233, 4, "", 0, 0, False, "ctrl+\u00e9", "ctrl+\u00e9")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b363b3233337e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1,
                        233,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+\u00e9",
                        "ctrl+shift+\u00e9",
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1,
                        233,
                        5,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+shift+\u00e9",
                        "ctrl+shift+\u00e9",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b383b3233337e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1,
                        233,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+\u00e9",
                        "ctrl+alt+shift+\u00e9",
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1,
                        233,
                        7,
                        "",
                        0,
                        0,
                        False,
                        "ctrl+alt+shift+\u00e9",
                        "ctrl+alt+shift+\u00e9",
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b337e",
            _steps(_step(7, _ev_unk(1, "1b5b32373b337e"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b32373b337e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b39373b317e",
            _steps(_step(12, _ev_unk(1, "1b5b32373b353b39373b317e"))),
            _scan(12, _evlist(_ev_unk(1, "1b5b32373b353b39373b317e"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3e343b306d",
            _steps(_step(7, _ev_val(6, 0))),
            _scan(7, _evlist(_ev_val(6, 0))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3e343b316d",
            _steps(_step(7, _ev_val(6, 1))),
            _scan(7, _evlist(_ev_val(6, 1))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3e343b326d",
            _steps(_step(7, _ev_val(6, 2))),
            _scan(7, _evlist(_ev_val(6, 2))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3e346d",
            _steps(_step(5, _ev_unk(1, "1b5b3e346d"))),
            _scan(5, _evlist(_ev_unk(1, "1b5b3e346d"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3e313b326d",
            _steps(_step(7, _ev_unk(1, "1b5b3e313b326d"))),
            _scan(7, _evlist(_ev_unk(1, "1b5b3e313b326d"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_partial_cases() raises -> List[W13Case]:
    """decode/sequences_and_partials.json: concatenated and partial input."""
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "6162631b5b411b5b3c303b313b314d1b5b4978797a",
            _steps(
                _step(1, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a")),
                _step(1, _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b")),
                _step(1, _ev_key(1, 99, 0, "c", 0, 0, False, "c", "c")),
                _step(3, _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up")),
                _step(9, _ev(-1)),
                _step(3, _ev(10)),
                _step(1, _ev_key(1, 120, 0, "x", 0, 0, False, "x", "x")),
                _step(1, _ev_key(1, 121, 0, "y", 0, 0, False, "y", "y")),
                _step(1, _ev_key(1, 122, 0, "z", 0, 0, False, "z", "z")),
            ),
            _scan(
                21,
                _evlist(
                    _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"),
                    _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b"),
                    _ev_key(1, 99, 0, "c", 0, 0, False, "c", "c"),
                    _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"),
                    _ev(-1),
                    _ev(10),
                    _ev_key(1, 120, 0, "x", 0, 0, False, "x", "x"),
                    _ev_key(1, 121, 0, "y", 0, 0, False, "y", "y"),
                    _ev_key(1, 122, 0, "z", 0, 0, False, "z", "z"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            False,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b7a1b4f7a1b4f32201b503f313b323a332b7a4142431b5c",
            _steps(
                _step(3, _ev_unk(1, "1b5b7a")),
                _step(3, _ev_unk(2, "1b4f7a")),
                _step(3, _ev_unk(0, "1b4f32")),
                _step(1, _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space")),
                _step(15, _ev_unk(4, "1b503f313b323a332b7a4142431b5c")),
            ),
            _scan(6, _evlist(_ev_unk(1, "1b5b7a"), _ev_unk(2, "1b4f7a"))),
            _scan(
                19,
                _evlist(
                    _ev_unk(0, "1b4f32"),
                    _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"),
                    _ev_unk(4, "1b503f313b323a332b7a4142431b5c"),
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5d35321b5c1b5d35323b633b211b5c1b5d35323b633b61476b3d1b5c",
            _steps(_step(6, _ev(-1)), _step(10, _ev(-1)), _step(13, _ev(-1))),
            _scan(29, _evlist(_ev(-1), _ev(-1), _ev(-1))),
            _scan(0, _evlist()),
            False,
            False,
        )
    )
    cases.append(
        _case(
            0,
            "1b5d373530313b3f071b5d373530313b3f1b5c1b5d373530313b3f666f6f3d3107",
            _steps(_step(9, _ev(-1)), _step(10, _ev(-1)), _step(14, _ev(-1))),
            _scan(33, _evlist(_ev(-1), _ev(-1), _ev(-1))),
            _scan(0, _evlist()),
            False,
            False,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b401b5b5e1b5b7e",
            _steps(
                _step(3, _ev_unk(1, "1b5b40")),
                _step(3, _ev_unk(1, "1b5b5e")),
                _step(3, _ev_unk(1, "1b5b7e")),
            ),
            _scan(
                9,
                _evlist(
                    _ev_unk(1, "1b5b40"), _ev_unk(1, "1b5b5e"), _ev_unk(1, "1b5b7e")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "611b",
            _steps(
                _step(1, _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a")),
                _step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
            ),
            _scan(1, _evlist(_ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"))),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b411b5b",
            _steps(
                _step(3, _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up")),
                _step(2, _ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+[")),
            ),
            _scan(3, _evlist(_ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"))),
            _scan(2, _evlist(_ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b35",
            _steps(_step(5, _ev_unk(0, "1b5b313b35"))),
            _scan(0, _evlist()),
            _scan(5, _evlist(_ev_unk(0, "1b5b313b35"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5d31313b7267623a303030302f30303030",
            _steps(_step(18, _ev_unk(0, "1b5d31313b7267623a303030302f30303030"))),
            _scan(0, _evlist()),
            _scan(18, _evlist(_ev_unk(0, "1b5d31313b7267623a303030302f30303030"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b503e7c6b69747479",
            _steps(_step(9, _ev_unk(0, "1b503e7c6b69747479"))),
            _scan(0, _evlist()),
            _scan(9, _evlist(_ev_unk(0, "1b503e7c6b69747479"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5f47693d31",
            _steps(_step(6, _ev_unk(0, "1b5f47693d31"))),
            _scan(0, _evlist()),
            _scan(6, _evlist(_ev_unk(0, "1b5f47693d31"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b3c303b313b31",
            _steps(_step(8, _ev_unk(0, "1b5b3c303b313b31"))),
            _scan(0, _evlist()),
            _scan(8, _evlist(_ev_unk(0, "1b5b3c303b313b31"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b4d20",
            _steps(
                _step(3, _ev_unk(1, "1b5b4d")),
                _step(1, _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space")),
            ),
            _scan(
                4,
                _evlist(
                    _ev_unk(1, "1b5b4d"),
                    _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"),
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f",
            _steps(
                _step(
                    2, _ev_key(1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b",
            _steps(_step(2, _ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5d",
            _steps(_step(2, _ev_key(1, 93, 2, "", 0, 0, False, "alt+]", "alt+]"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 93, 2, "", 0, 0, False, "alt+]", "alt+]"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b50",
            _steps(
                _step(
                    2, _ev_key(1, 112, 3, "", 0, 0, False, "alt+shift+p", "alt+shift+p")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 112, 3, "", 0, 0, False, "alt+shift+p", "alt+shift+p")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5f",
            _steps(_step(2, _ev_key(1, 95, 2, "", 0, 0, False, "alt+_", "alt+_"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 95, 2, "", 0, 0, False, "alt+_", "alt+_"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5e",
            _steps(_step(2, _ev_key(1, 94, 2, "", 0, 0, False, "alt+^", "alt+^"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 94, 2, "", 0, 0, False, "alt+^", "alt+^"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b58",
            _steps(
                _step(
                    2, _ev_key(1, 120, 3, "", 0, 0, False, "alt+shift+x", "alt+shift+x")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 120, 3, "", 0, 0, False, "alt+shift+x", "alt+shift+x")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b1b5b",
            _steps(_step(3, _ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            _scan(3, _evlist(_ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+["))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


def w13_legacy_flag_cases() raises -> List[W13Case]:
    """decode/legacy_flags.json: the same inputs under each LegacyKeyEncoding flag alone and all together.
    """
    var cases = List[W13Case]()
    cases.append(
        _case(
            0,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            0,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "00",
            _steps(_step(1, _ev_key(1, 64, 4, "", 0, 0, False, "ctrl+@", "ctrl+@"))),
            _scan(1, _evlist(_ev_key(1, 64, 4, "", 0, 0, False, "ctrl+@", "ctrl+@"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b00",
            _steps(
                _step(2, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            1,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "09",
            _steps(_step(1, _ev_key(1, 105, 4, "", 0, 0, False, "ctrl+i", "ctrl+i"))),
            _scan(1, _evlist(_ev_key(1, 105, 4, "", 0, 0, False, "ctrl+i", "ctrl+i"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b09",
            _steps(
                _step(
                    2, _ev_key(1, 105, 6, "", 0, 0, False, "ctrl+alt+i", "ctrl+alt+i")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 105, 6, "", 0, 0, False, "ctrl+alt+i", "ctrl+alt+i")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            2,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "0d",
            _steps(_step(1, _ev_key(1, 109, 4, "", 0, 0, False, "ctrl+m", "ctrl+m"))),
            _scan(1, _evlist(_ev_key(1, 109, 4, "", 0, 0, False, "ctrl+m", "ctrl+m"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b0d",
            _steps(
                _step(
                    2, _ev_key(1, 109, 6, "", 0, 0, False, "ctrl+alt+m", "ctrl+alt+m")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 109, 6, "", 0, 0, False, "ctrl+alt+m", "ctrl+alt+m")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            4,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            8,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "7f",
            _steps(
                _step(1, _ev_key(1, 1114120, 0, "", 0, 0, False, "delete", "delete"))
            ),
            _scan(
                1, _evlist(_ev_key(1, 1114120, 0, "", 0, 0, False, "delete", "delete"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(1, 1114120, 2, "", 0, 0, False, "alt+delete", "alt+delete"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 1114120, 2, "", 0, 0, False, "alt+delete", "alt+delete")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            16,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114118, 0, "", 0, 0, False, "find", "find"))),
            _scan(4, _evlist(_ev_key(1, 1114118, 0, "", 0, 0, False, "find", "find"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114118, 4, "", 0, 0, False, "ctrl+find", "ctrl+find")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114118, 4, "", 0, 0, False, "ctrl+find", "ctrl+find")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            32,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b347e",
            _steps(
                _step(4, _ev_key(1, 1114121, 0, "", 0, 0, False, "select", "select"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114121, 0, "", 0, 0, False, "select", "select"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b343b337e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114121, 2, "", 0, 0, False, "alt+select", "alt+select"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114121, 2, "", 0, 0, False, "alt+select", "alt+select")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            64,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "00",
            _steps(
                _step(1, _ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 32, 4, "", 0, 0, False, "ctrl+space", "ctrl+space")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "09",
            _steps(_step(1, _ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(1, _evlist(_ev_key(1, 9, 0, "", 0, 0, False, "tab", "tab"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "0d",
            _steps(_step(1, _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(1, _evlist(_ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "7f",
            _steps(
                _step(1, _ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace"))
            ),
            _scan(
                1,
                _evlist(_ev_key(1, 127, 0, "", 0, 0, False, "backspace", "backspace")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b00",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 32, 6, "", 0, 0, False, "ctrl+alt+space", "ctrl+alt+space"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b09",
            _steps(_step(2, _ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            _scan(0, _evlist()),
            _scan(2, _evlist(_ev_key(1, 9, 2, "", 0, 0, False, "alt+tab", "alt+tab"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b0d",
            _steps(
                _step(2, _ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            _scan(0, _evlist()),
            _scan(
                2, _evlist(_ev_key(1, 13, 2, "", 0, 0, False, "alt+enter", "alt+enter"))
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    ),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(
                        1, 127, 2, "", 0, 0, False, "alt+backspace", "alt+backspace"
                    )
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(4, _evlist(_ev_key(1, 1114124, 0, "", 0, 0, False, "home", "home"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b347e",
            _steps(_step(4, _ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(4, _evlist(_ev_key(1, 1114125, 0, "", 0, 0, False, "end", "end"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114124, 4, "", 0, 0, False, "ctrl+home", "ctrl+home")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b343b337e",
            _steps(
                _step(6, _ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114125, 2, "", 0, 0, False, "alt+end", "alt+end")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            128,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "00",
            _steps(_step(1, _ev_key(1, 64, 4, "", 0, 0, False, "ctrl+@", "ctrl+@"))),
            _scan(1, _evlist(_ev_key(1, 64, 4, "", 0, 0, False, "ctrl+@", "ctrl+@"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "09",
            _steps(_step(1, _ev_key(1, 105, 4, "", 0, 0, False, "ctrl+i", "ctrl+i"))),
            _scan(1, _evlist(_ev_key(1, 105, 4, "", 0, 0, False, "ctrl+i", "ctrl+i"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "0d",
            _steps(_step(1, _ev_key(1, 109, 4, "", 0, 0, False, "ctrl+m", "ctrl+m"))),
            _scan(1, _evlist(_ev_key(1, 109, 4, "", 0, 0, False, "ctrl+m", "ctrl+m"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b",
            _steps(_step(1, _ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            _scan(0, _evlist()),
            _scan(1, _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc"))),
            True,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "7f",
            _steps(
                _step(1, _ev_key(1, 1114120, 0, "", 0, 0, False, "delete", "delete"))
            ),
            _scan(
                1, _evlist(_ev_key(1, 1114120, 0, "", 0, 0, False, "delete", "delete"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "08",
            _steps(_step(1, _ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(1, _evlist(_ev_key(1, 104, 4, "", 0, 0, False, "ctrl+h", "ctrl+h"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b00",
            _steps(
                _step(2, _ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@"))
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(_ev_key(1, 64, 6, "", 0, 0, False, "ctrl+alt+@", "ctrl+alt+@")),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b09",
            _steps(
                _step(
                    2, _ev_key(1, 105, 6, "", 0, 0, False, "ctrl+alt+i", "ctrl+alt+i")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 105, 6, "", 0, 0, False, "ctrl+alt+i", "ctrl+alt+i")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b0d",
            _steps(
                _step(
                    2, _ev_key(1, 109, 6, "", 0, 0, False, "ctrl+alt+m", "ctrl+alt+m")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 109, 6, "", 0, 0, False, "ctrl+alt+m", "ctrl+alt+m")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b7f",
            _steps(
                _step(
                    2,
                    _ev_key(1, 1114120, 2, "", 0, 0, False, "alt+delete", "alt+delete"),
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 1114120, 2, "", 0, 0, False, "alt+delete", "alt+delete")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b08",
            _steps(
                _step(
                    2, _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                )
            ),
            _scan(0, _evlist()),
            _scan(
                2,
                _evlist(
                    _ev_key(1, 104, 6, "", 0, 0, False, "ctrl+alt+h", "ctrl+alt+h")
                ),
            ),
            True,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b317e",
            _steps(_step(4, _ev_key(1, 1114118, 0, "", 0, 0, False, "find", "find"))),
            _scan(4, _evlist(_ev_key(1, 1114118, 0, "", 0, 0, False, "find", "find"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b347e",
            _steps(
                _step(4, _ev_key(1, 1114121, 0, "", 0, 0, False, "select", "select"))
            ),
            _scan(
                4, _evlist(_ev_key(1, 1114121, 0, "", 0, 0, False, "select", "select"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b313b357e",
            _steps(
                _step(
                    6, _ev_key(1, 1114118, 4, "", 0, 0, False, "ctrl+find", "ctrl+find")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114118, 4, "", 0, 0, False, "ctrl+find", "ctrl+find")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b343b337e",
            _steps(
                _step(
                    6,
                    _ev_key(1, 1114121, 2, "", 0, 0, False, "alt+select", "alt+select"),
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114121, 2, "", 0, 0, False, "alt+select", "alt+select")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b32357e",
            _steps(_step(5, _ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(5, _evlist(_ev_key(1, 1114168, 0, "", 0, 0, False, "f13", "f13"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b33347e",
            _steps(_step(5, _ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(5, _evlist(_ev_key(1, 1114175, 0, "", 0, 0, False, "f20", "f20"))),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b313b3250",
            _steps(
                _step(
                    6, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b313b3550",
            _steps(
                _step(6, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                6,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b31353b327e",
            _steps(
                _step(
                    7, _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114160, 1, "", 0, 0, False, "shift+f5", "shift+f5")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b32333b357e",
            _steps(
                _step(
                    7, _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                )
            ),
            _scan(
                7,
                _evlist(
                    _ev_key(1, 1114166, 4, "", 0, 0, False, "ctrl+f11", "ctrl+f11")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b313b3252",
            _steps(
                _step(6, _ev_multi(1114158, 1, "", 0, 0, 1, 0, "shift+f3", "shift+f3"))
            ),
            _scan(
                6,
                _evlist(
                    _ev_key(1, 1114158, 1, "", 0, 0, False, "shift+f3", "shift+f3")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b4f3250",
            _steps(
                _step(
                    4, _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                )
            ),
            _scan(
                4,
                _evlist(
                    _ev_key(1, 1114156, 1, "", 0, 0, False, "shift+f1", "shift+f1")
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b31315e",
            _steps(
                _step(5, _ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1"))
            ),
            _scan(
                5,
                _evlist(_ev_key(1, 1114156, 4, "", 0, 0, False, "ctrl+f1", "ctrl+f1")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b32373b353b397e",
            _steps(_step(9, _ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))),
            _scan(
                9, _evlist(_ev_key(1, 9, 4, "", 0, 0, False, "ctrl+tab", "ctrl+tab"))
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b32373b353b31337e",
            _steps(
                _step(
                    10, _ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")
                )
            ),
            _scan(
                10,
                _evlist(_ev_key(1, 13, 4, "", 0, 0, False, "ctrl+enter", "ctrl+enter")),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    cases.append(
        _case(
            255,
            "1b5b32373b353b3132377e",
            _steps(
                _step(
                    11,
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    ),
                )
            ),
            _scan(
                11,
                _evlist(
                    _ev_key(
                        1, 127, 4, "", 0, 0, False, "ctrl+backspace", "ctrl+backspace"
                    )
                ),
            ),
            _scan(0, _evlist()),
            False,
            True,
        )
    )
    return cases^


struct W13BuilderMethod(Copyable, Movable):
    var name: String
    var set_from_0: Int
    var set_from_all: Int
    var clear_from_0: Int
    var clear_from_all: Int

    def __init__(out self, name: String, a: Int, b: Int, c: Int, dd: Int):
        self.name = name
        self.set_from_0 = a
        self.set_from_all = b
        self.clear_from_0 = c
        self.clear_from_all = dd


def w13_legacy_builder() raises -> Tuple[Int, List[W13BuilderMethod]]:
    """decode/legacy_builder.json: LegacyKeyEncoding builder set/clear bits."""
    var methods = List[W13BuilderMethod]()
    methods.append(W13BuilderMethod("CtrlAt", 1, 255, 0, 254))
    methods.append(W13BuilderMethod("CtrlI", 2, 255, 0, 253))
    methods.append(W13BuilderMethod("CtrlM", 4, 255, 0, 251))
    methods.append(W13BuilderMethod("CtrlOpenBracket", 8, 255, 0, 247))
    methods.append(W13BuilderMethod("Backspace", 16, 255, 0, 239))
    methods.append(W13BuilderMethod("Find", 32, 255, 0, 223))
    methods.append(W13BuilderMethod("Select", 64, 255, 0, 191))
    methods.append(W13BuilderMethod("FKeys", 128, 255, 0, 127))
    return (255, methods^)


struct W13KeyEntry(Copyable, Movable):
    var seq: List[UInt8]
    var code: Int
    var mod: Int
    var text: String
    var shifted: Int
    var base: Int
    var decoder_agrees: Bool

    def __init__(
        out self,
        seq: String,
        code: Int,
        mod: Int,
        text: String,
        shifted: Int,
        base: Int,
        agrees: Bool,
    ):
        self.seq = _hbytes(seq)
        self.code = code
        self.mod = mod
        self.text = text
        self.shifted = shifted
        self.base = base
        self.decoder_agrees = agrees


def _ke(
    seq: String,
    code: Int,
    mod: Int,
    text: String,
    shifted: Int,
    base: Int,
    agrees: Bool,
) -> W13KeyEntry:
    return W13KeyEntry(seq, code, mod, text, shifted, base, agrees)


def w13_keytable_cases() raises -> List[W13KeyEntry]:
    """keytable/default.json: the default lookup table, sorted by sequence."""
    var entries = List[W13KeyEntry]()
    entries.append(_ke("00", 32, 4, "", 0, 0, True))
    entries.append(_ke("01", 97, 4, "", 0, 0, True))
    entries.append(_ke("02", 98, 4, "", 0, 0, True))
    entries.append(_ke("03", 99, 4, "", 0, 0, True))
    entries.append(_ke("04", 100, 4, "", 0, 0, True))
    entries.append(_ke("05", 101, 4, "", 0, 0, True))
    entries.append(_ke("06", 102, 4, "", 0, 0, True))
    entries.append(_ke("07", 103, 4, "", 0, 0, True))
    entries.append(_ke("08", 104, 4, "", 0, 0, True))
    entries.append(_ke("09", 9, 0, "", 0, 0, True))
    entries.append(_ke("0a", 106, 4, "", 0, 0, True))
    entries.append(_ke("0b", 107, 4, "", 0, 0, True))
    entries.append(_ke("0c", 108, 4, "", 0, 0, True))
    entries.append(_ke("0d", 13, 0, "", 0, 0, True))
    entries.append(_ke("0e", 110, 4, "", 0, 0, True))
    entries.append(_ke("0f", 111, 4, "", 0, 0, True))
    entries.append(_ke("10", 112, 4, "", 0, 0, True))
    entries.append(_ke("11", 113, 4, "", 0, 0, True))
    entries.append(_ke("12", 114, 4, "", 0, 0, True))
    entries.append(_ke("13", 115, 4, "", 0, 0, True))
    entries.append(_ke("14", 116, 4, "", 0, 0, True))
    entries.append(_ke("15", 117, 4, "", 0, 0, True))
    entries.append(_ke("16", 118, 4, "", 0, 0, True))
    entries.append(_ke("17", 119, 4, "", 0, 0, True))
    entries.append(_ke("18", 120, 4, "", 0, 0, True))
    entries.append(_ke("19", 121, 4, "", 0, 0, True))
    entries.append(_ke("1a", 122, 4, "", 0, 0, True))
    entries.append(_ke("1b", 27, 0, "", 0, 0, True))
    entries.append(_ke("1b00", 32, 6, "", 0, 0, True))
    entries.append(_ke("1b01", 97, 6, "", 0, 0, True))
    entries.append(_ke("1b02", 98, 6, "", 0, 0, True))
    entries.append(_ke("1b03", 99, 6, "", 0, 0, True))
    entries.append(_ke("1b04", 100, 6, "", 0, 0, True))
    entries.append(_ke("1b05", 101, 6, "", 0, 0, True))
    entries.append(_ke("1b06", 102, 6, "", 0, 0, True))
    entries.append(_ke("1b07", 103, 6, "", 0, 0, True))
    entries.append(_ke("1b08", 104, 6, "", 0, 0, True))
    entries.append(_ke("1b09", 9, 2, "", 0, 0, True))
    entries.append(_ke("1b0a", 106, 6, "", 0, 0, True))
    entries.append(_ke("1b0b", 107, 6, "", 0, 0, True))
    entries.append(_ke("1b0c", 108, 6, "", 0, 0, True))
    entries.append(_ke("1b0d", 13, 2, "", 0, 0, True))
    entries.append(_ke("1b0e", 110, 6, "", 0, 0, True))
    entries.append(_ke("1b0f", 111, 6, "", 0, 0, True))
    entries.append(_ke("1b10", 112, 6, "", 0, 0, True))
    entries.append(_ke("1b11", 113, 6, "", 0, 0, True))
    entries.append(_ke("1b12", 114, 6, "", 0, 0, True))
    entries.append(_ke("1b13", 115, 6, "", 0, 0, True))
    entries.append(_ke("1b14", 116, 6, "", 0, 0, True))
    entries.append(_ke("1b15", 117, 6, "", 0, 0, True))
    entries.append(_ke("1b16", 118, 6, "", 0, 0, True))
    entries.append(_ke("1b17", 119, 6, "", 0, 0, True))
    entries.append(_ke("1b18", 120, 6, "", 0, 0, True))
    entries.append(_ke("1b19", 121, 6, "", 0, 0, True))
    entries.append(_ke("1b1a", 122, 6, "", 0, 0, True))
    entries.append(_ke("1b1b", 27, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f41", 1114113, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f42", 1114114, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f43", 1114115, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f44", 1114116, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f45", 1114117, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f46", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f48", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f4d", 1114126, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f50", 1114156, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f51", 1114157, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f52", 1114158, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f53", 1114159, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f58", 1114127, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f61", 1114113, 6, "", 0, 0, True))
    entries.append(_ke("1b1b4f62", 1114114, 6, "", 0, 0, True))
    entries.append(_ke("1b1b4f63", 1114115, 6, "", 0, 0, True))
    entries.append(_ke("1b1b4f64", 1114116, 6, "", 0, 0, True))
    entries.append(_ke("1b1b4f6a", 1114128, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f6b", 1114129, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f6c", 1114130, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f6d", 1114131, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f6e", 1114132, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f6f", 1114133, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f70", 1114134, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f71", 1114135, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f72", 1114136, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f73", 1114137, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f74", 1114138, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f75", 1114139, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f76", 1114140, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f77", 1114141, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f78", 1114142, 2, "", 0, 0, True))
    entries.append(_ke("1b1b4f79", 1114143, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3124", 1114124, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313124", 1114156, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313140", 1114156, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31315e", 1114156, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31317e", 1114156, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313224", 1114157, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313240", 1114157, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31325e", 1114157, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31327e", 1114157, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313324", 1114158, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313340", 1114158, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31335e", 1114158, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31337e", 1114158, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313424", 1114159, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313440", 1114159, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31345e", 1114159, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31347e", 1114159, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313524", 1114160, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313540", 1114160, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31355e", 1114160, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31357e", 1114160, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313724", 1114161, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313740", 1114161, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31375e", 1114161, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31377e", 1114161, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313824", 1114162, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313840", 1114162, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31385e", 1114162, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31387e", 1114162, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b313924", 1114163, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b313940", 1114163, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b31395e", 1114163, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b31397e", 1114163, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3140", 1114124, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b315e", 1114124, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b317e", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3224", 1114119, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323024", 1114164, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323040", 1114164, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32305e", 1114164, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32307e", 1114164, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323124", 1114165, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323140", 1114165, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32315e", 1114165, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32317e", 1114165, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323324", 1114166, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323340", 1114166, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32335e", 1114166, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32337e", 1114166, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323424", 1114167, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323440", 1114167, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32345e", 1114167, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32347e", 1114167, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323524", 1114168, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323540", 1114168, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32355e", 1114168, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32357e", 1114168, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323624", 1114169, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323640", 1114169, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32365e", 1114169, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32367e", 1114169, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323824", 1114170, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323840", 1114170, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32385e", 1114170, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32387e", 1114170, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b323924", 1114171, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b323940", 1114171, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b32395e", 1114171, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b32397e", 1114171, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3240", 1114119, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b325e", 1114119, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b327e", 1114119, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3324", 1114120, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b333124", 1114172, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b333140", 1114172, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b33315e", 1114172, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b33317e", 1114172, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b333224", 1114173, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b333240", 1114173, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b33325e", 1114173, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b33327e", 1114173, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b333324", 1114174, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b333340", 1114174, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b33335e", 1114174, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b33337e", 1114174, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b333424", 1114175, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b333440", 1114175, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b33345e", 1114175, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b33347e", 1114175, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3340", 1114120, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b335e", 1114120, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b337e", 1114120, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3424", 1114125, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b3440", 1114125, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b345e", 1114125, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b347e", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3524", 1114122, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b3540", 1114122, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b355e", 1114122, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b357e", 1114122, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3624", 1114123, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b3640", 1114123, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b365e", 1114123, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b367e", 1114123, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3724", 1114124, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b3740", 1114124, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b375e", 1114124, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b377e", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b3824", 1114125, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b3840", 1114125, 7, "", 0, 0, True))
    entries.append(_ke("1b1b5b385e", 1114125, 6, "", 0, 0, True))
    entries.append(_ke("1b1b5b387e", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b41", 1114113, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b42", 1114114, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b43", 1114115, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b44", 1114116, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b45", 1114117, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b46", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b48", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b50", 1114156, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b51", 1114157, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b52", 1114158, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b53", 1114159, 2, "", 0, 0, True))
    entries.append(_ke("1b1b5b5a", 9, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b61", 1114113, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b62", 1114114, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b63", 1114115, 3, "", 0, 0, True))
    entries.append(_ke("1b1b5b64", 1114116, 3, "", 0, 0, True))
    entries.append(_ke("1b1c", 92, 6, "", 0, 0, True))
    entries.append(_ke("1b1d", 93, 6, "", 0, 0, True))
    entries.append(_ke("1b1e", 94, 6, "", 0, 0, True))
    entries.append(_ke("1b1f", 95, 6, "", 0, 0, True))
    entries.append(_ke("1b20", 32, 2, "", 0, 0, True))
    entries.append(_ke("1b4f31304d", 1114126, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313058", 1114127, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31306a", 1114128, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31306b", 1114129, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31306c", 1114130, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31306d", 1114131, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31306e", 1114132, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31306f", 1114133, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313070", 1114134, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313071", 1114135, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313072", 1114136, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313073", 1114137, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313074", 1114138, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313075", 1114139, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313076", 1114140, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313077", 1114141, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313078", 1114142, 9, "", 0, 0, True))
    entries.append(_ke("1b4f313079", 1114143, 9, "", 0, 0, True))
    entries.append(_ke("1b4f31314d", 1114126, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313158", 1114127, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31316a", 1114128, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31316b", 1114129, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31316c", 1114130, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31316d", 1114131, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31316e", 1114132, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31316f", 1114133, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313170", 1114134, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313171", 1114135, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313172", 1114136, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313173", 1114137, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313174", 1114138, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313175", 1114139, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313176", 1114140, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313177", 1114141, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313178", 1114142, 10, "", 0, 0, True))
    entries.append(_ke("1b4f313179", 1114143, 10, "", 0, 0, True))
    entries.append(_ke("1b4f31324d", 1114126, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313258", 1114127, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31326a", 1114128, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31326b", 1114129, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31326c", 1114130, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31326d", 1114131, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31326e", 1114132, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31326f", 1114133, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313270", 1114134, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313271", 1114135, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313272", 1114136, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313273", 1114137, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313274", 1114138, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313275", 1114139, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313276", 1114140, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313277", 1114141, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313278", 1114142, 11, "", 0, 0, True))
    entries.append(_ke("1b4f313279", 1114143, 11, "", 0, 0, True))
    entries.append(_ke("1b4f31334d", 1114126, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313358", 1114127, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31336a", 1114128, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31336b", 1114129, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31336c", 1114130, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31336d", 1114131, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31336e", 1114132, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31336f", 1114133, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313370", 1114134, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313371", 1114135, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313372", 1114136, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313373", 1114137, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313374", 1114138, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313375", 1114139, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313376", 1114140, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313377", 1114141, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313378", 1114142, 12, "", 0, 0, True))
    entries.append(_ke("1b4f313379", 1114143, 12, "", 0, 0, True))
    entries.append(_ke("1b4f31344d", 1114126, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313458", 1114127, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31346a", 1114128, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31346b", 1114129, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31346c", 1114130, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31346d", 1114131, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31346e", 1114132, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31346f", 1114133, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313470", 1114134, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313471", 1114135, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313472", 1114136, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313473", 1114137, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313474", 1114138, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313475", 1114139, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313476", 1114140, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313477", 1114141, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313478", 1114142, 13, "", 0, 0, True))
    entries.append(_ke("1b4f313479", 1114143, 13, "", 0, 0, True))
    entries.append(_ke("1b4f31354d", 1114126, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313558", 1114127, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31356a", 1114128, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31356b", 1114129, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31356c", 1114130, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31356d", 1114131, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31356e", 1114132, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31356f", 1114133, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313570", 1114134, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313571", 1114135, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313572", 1114136, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313573", 1114137, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313574", 1114138, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313575", 1114139, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313576", 1114140, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313577", 1114141, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313578", 1114142, 14, "", 0, 0, True))
    entries.append(_ke("1b4f313579", 1114143, 14, "", 0, 0, True))
    entries.append(_ke("1b4f31364d", 1114126, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313658", 1114127, 15, "", 0, 0, True))
    entries.append(_ke("1b4f31366a", 1114128, 15, "", 0, 0, True))
    entries.append(_ke("1b4f31366b", 1114129, 15, "", 0, 0, True))
    entries.append(_ke("1b4f31366c", 1114130, 15, "", 0, 0, True))
    entries.append(_ke("1b4f31366d", 1114131, 15, "", 0, 0, True))
    entries.append(_ke("1b4f31366e", 1114132, 15, "", 0, 0, True))
    entries.append(_ke("1b4f31366f", 1114133, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313670", 1114134, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313671", 1114135, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313672", 1114136, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313673", 1114137, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313674", 1114138, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313675", 1114139, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313676", 1114140, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313677", 1114141, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313678", 1114142, 15, "", 0, 0, True))
    entries.append(_ke("1b4f313679", 1114143, 15, "", 0, 0, True))
    entries.append(_ke("1b4f324d", 1114126, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3258", 1114127, 1, "", 0, 0, True))
    entries.append(_ke("1b4f326a", 1114128, 1, "", 0, 0, True))
    entries.append(_ke("1b4f326b", 1114129, 1, "", 0, 0, True))
    entries.append(_ke("1b4f326c", 1114130, 1, "", 0, 0, True))
    entries.append(_ke("1b4f326d", 1114131, 1, "", 0, 0, True))
    entries.append(_ke("1b4f326e", 1114132, 1, "", 0, 0, True))
    entries.append(_ke("1b4f326f", 1114133, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3270", 1114134, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3271", 1114135, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3272", 1114136, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3273", 1114137, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3274", 1114138, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3275", 1114139, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3276", 1114140, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3277", 1114141, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3278", 1114142, 1, "", 0, 0, True))
    entries.append(_ke("1b4f3279", 1114143, 1, "", 0, 0, True))
    entries.append(_ke("1b4f334d", 1114126, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3358", 1114127, 2, "", 0, 0, True))
    entries.append(_ke("1b4f336a", 1114128, 2, "", 0, 0, True))
    entries.append(_ke("1b4f336b", 1114129, 2, "", 0, 0, True))
    entries.append(_ke("1b4f336c", 1114130, 2, "", 0, 0, True))
    entries.append(_ke("1b4f336d", 1114131, 2, "", 0, 0, True))
    entries.append(_ke("1b4f336e", 1114132, 2, "", 0, 0, True))
    entries.append(_ke("1b4f336f", 1114133, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3370", 1114134, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3371", 1114135, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3372", 1114136, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3373", 1114137, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3374", 1114138, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3375", 1114139, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3376", 1114140, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3377", 1114141, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3378", 1114142, 2, "", 0, 0, True))
    entries.append(_ke("1b4f3379", 1114143, 2, "", 0, 0, True))
    entries.append(_ke("1b4f344d", 1114126, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3458", 1114127, 3, "", 0, 0, True))
    entries.append(_ke("1b4f346a", 1114128, 3, "", 0, 0, True))
    entries.append(_ke("1b4f346b", 1114129, 3, "", 0, 0, True))
    entries.append(_ke("1b4f346c", 1114130, 3, "", 0, 0, True))
    entries.append(_ke("1b4f346d", 1114131, 3, "", 0, 0, True))
    entries.append(_ke("1b4f346e", 1114132, 3, "", 0, 0, True))
    entries.append(_ke("1b4f346f", 1114133, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3470", 1114134, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3471", 1114135, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3472", 1114136, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3473", 1114137, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3474", 1114138, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3475", 1114139, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3476", 1114140, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3477", 1114141, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3478", 1114142, 3, "", 0, 0, True))
    entries.append(_ke("1b4f3479", 1114143, 3, "", 0, 0, True))
    entries.append(_ke("1b4f354d", 1114126, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3558", 1114127, 4, "", 0, 0, True))
    entries.append(_ke("1b4f356a", 1114128, 4, "", 0, 0, True))
    entries.append(_ke("1b4f356b", 1114129, 4, "", 0, 0, True))
    entries.append(_ke("1b4f356c", 1114130, 4, "", 0, 0, True))
    entries.append(_ke("1b4f356d", 1114131, 4, "", 0, 0, True))
    entries.append(_ke("1b4f356e", 1114132, 4, "", 0, 0, True))
    entries.append(_ke("1b4f356f", 1114133, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3570", 1114134, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3571", 1114135, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3572", 1114136, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3573", 1114137, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3574", 1114138, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3575", 1114139, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3576", 1114140, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3577", 1114141, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3578", 1114142, 4, "", 0, 0, True))
    entries.append(_ke("1b4f3579", 1114143, 4, "", 0, 0, True))
    entries.append(_ke("1b4f364d", 1114126, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3658", 1114127, 5, "", 0, 0, True))
    entries.append(_ke("1b4f366a", 1114128, 5, "", 0, 0, True))
    entries.append(_ke("1b4f366b", 1114129, 5, "", 0, 0, True))
    entries.append(_ke("1b4f366c", 1114130, 5, "", 0, 0, True))
    entries.append(_ke("1b4f366d", 1114131, 5, "", 0, 0, True))
    entries.append(_ke("1b4f366e", 1114132, 5, "", 0, 0, True))
    entries.append(_ke("1b4f366f", 1114133, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3670", 1114134, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3671", 1114135, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3672", 1114136, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3673", 1114137, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3674", 1114138, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3675", 1114139, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3676", 1114140, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3677", 1114141, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3678", 1114142, 5, "", 0, 0, True))
    entries.append(_ke("1b4f3679", 1114143, 5, "", 0, 0, True))
    entries.append(_ke("1b4f374d", 1114126, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3758", 1114127, 6, "", 0, 0, True))
    entries.append(_ke("1b4f376a", 1114128, 6, "", 0, 0, True))
    entries.append(_ke("1b4f376b", 1114129, 6, "", 0, 0, True))
    entries.append(_ke("1b4f376c", 1114130, 6, "", 0, 0, True))
    entries.append(_ke("1b4f376d", 1114131, 6, "", 0, 0, True))
    entries.append(_ke("1b4f376e", 1114132, 6, "", 0, 0, True))
    entries.append(_ke("1b4f376f", 1114133, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3770", 1114134, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3771", 1114135, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3772", 1114136, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3773", 1114137, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3774", 1114138, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3775", 1114139, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3776", 1114140, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3777", 1114141, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3778", 1114142, 6, "", 0, 0, True))
    entries.append(_ke("1b4f3779", 1114143, 6, "", 0, 0, True))
    entries.append(_ke("1b4f384d", 1114126, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3858", 1114127, 7, "", 0, 0, True))
    entries.append(_ke("1b4f386a", 1114128, 7, "", 0, 0, True))
    entries.append(_ke("1b4f386b", 1114129, 7, "", 0, 0, True))
    entries.append(_ke("1b4f386c", 1114130, 7, "", 0, 0, True))
    entries.append(_ke("1b4f386d", 1114131, 7, "", 0, 0, True))
    entries.append(_ke("1b4f386e", 1114132, 7, "", 0, 0, True))
    entries.append(_ke("1b4f386f", 1114133, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3870", 1114134, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3871", 1114135, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3872", 1114136, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3873", 1114137, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3874", 1114138, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3875", 1114139, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3876", 1114140, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3877", 1114141, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3878", 1114142, 7, "", 0, 0, True))
    entries.append(_ke("1b4f3879", 1114143, 7, "", 0, 0, True))
    entries.append(_ke("1b4f394d", 1114126, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3958", 1114127, 8, "", 0, 0, True))
    entries.append(_ke("1b4f396a", 1114128, 8, "", 0, 0, True))
    entries.append(_ke("1b4f396b", 1114129, 8, "", 0, 0, True))
    entries.append(_ke("1b4f396c", 1114130, 8, "", 0, 0, True))
    entries.append(_ke("1b4f396d", 1114131, 8, "", 0, 0, True))
    entries.append(_ke("1b4f396e", 1114132, 8, "", 0, 0, True))
    entries.append(_ke("1b4f396f", 1114133, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3970", 1114134, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3971", 1114135, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3972", 1114136, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3973", 1114137, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3974", 1114138, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3975", 1114139, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3976", 1114140, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3977", 1114141, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3978", 1114142, 8, "", 0, 0, True))
    entries.append(_ke("1b4f3979", 1114143, 8, "", 0, 0, True))
    entries.append(_ke("1b4f41", 1114113, 0, "", 0, 0, True))
    entries.append(_ke("1b4f42", 1114114, 0, "", 0, 0, True))
    entries.append(_ke("1b4f43", 1114115, 0, "", 0, 0, True))
    entries.append(_ke("1b4f44", 1114116, 0, "", 0, 0, True))
    entries.append(_ke("1b4f45", 1114117, 0, "", 0, 0, True))
    entries.append(_ke("1b4f46", 1114125, 0, "", 0, 0, True))
    entries.append(_ke("1b4f48", 1114124, 0, "", 0, 0, True))
    entries.append(_ke("1b4f4d", 1114126, 0, "", 0, 0, True))
    entries.append(_ke("1b4f50", 1114156, 0, "", 0, 0, True))
    entries.append(_ke("1b4f51", 1114157, 0, "", 0, 0, True))
    entries.append(_ke("1b4f52", 1114158, 0, "", 0, 0, True))
    entries.append(_ke("1b4f53", 1114159, 0, "", 0, 0, True))
    entries.append(_ke("1b4f58", 1114127, 0, "", 0, 0, True))
    entries.append(_ke("1b4f61", 1114113, 4, "", 0, 0, True))
    entries.append(_ke("1b4f62", 1114114, 4, "", 0, 0, True))
    entries.append(_ke("1b4f63", 1114115, 4, "", 0, 0, True))
    entries.append(_ke("1b4f64", 1114116, 4, "", 0, 0, True))
    entries.append(_ke("1b4f6a", 1114128, 0, "", 0, 0, True))
    entries.append(_ke("1b4f6b", 1114129, 0, "", 0, 0, True))
    entries.append(_ke("1b4f6c", 1114130, 0, "", 0, 0, True))
    entries.append(_ke("1b4f6d", 1114131, 0, "", 0, 0, True))
    entries.append(_ke("1b4f6e", 1114132, 0, "", 0, 0, True))
    entries.append(_ke("1b4f6f", 1114133, 0, "", 0, 0, True))
    entries.append(_ke("1b4f70", 1114134, 0, "", 0, 0, True))
    entries.append(_ke("1b4f71", 1114135, 0, "", 0, 0, True))
    entries.append(_ke("1b4f72", 1114136, 0, "", 0, 0, True))
    entries.append(_ke("1b4f73", 1114137, 0, "", 0, 0, True))
    entries.append(_ke("1b4f74", 1114138, 0, "", 0, 0, True))
    entries.append(_ke("1b4f75", 1114139, 0, "", 0, 0, True))
    entries.append(_ke("1b4f76", 1114140, 0, "", 0, 0, True))
    entries.append(_ke("1b4f77", 1114141, 0, "", 0, 0, True))
    entries.append(_ke("1b4f78", 1114142, 0, "", 0, 0, True))
    entries.append(_ke("1b4f79", 1114143, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3124", 1114124, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313124", 1114156, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31307e", 1114156, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31317e", 1114156, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31327e", 1114156, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31337e", 1114156, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31347e", 1114156, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31357e", 1114156, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31313b31367e", 1114156, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31313b327e", 1114156, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31313b337e", 1114156, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31313b347e", 1114156, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31313b357e", 1114156, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31313b367e", 1114156, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31313b377e", 1114156, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31313b387e", 1114156, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31313b397e", 1114156, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313140", 1114156, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31315e", 1114156, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31317e", 1114156, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313224", 1114157, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31307e", 1114157, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31317e", 1114157, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31327e", 1114157, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31337e", 1114157, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31347e", 1114157, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31357e", 1114157, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31323b31367e", 1114157, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31323b327e", 1114157, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31323b337e", 1114157, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31323b347e", 1114157, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31323b357e", 1114157, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31323b367e", 1114157, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31323b377e", 1114157, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31323b387e", 1114157, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31323b397e", 1114157, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313240", 1114157, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31325e", 1114157, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31327e", 1114157, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313324", 1114158, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31307e", 1114158, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31317e", 1114158, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31327e", 1114158, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31337e", 1114158, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31347e", 1114158, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31357e", 1114158, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31333b31367e", 1114158, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31333b327e", 1114158, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31333b337e", 1114158, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31333b347e", 1114158, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31333b357e", 1114158, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31333b367e", 1114158, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31333b377e", 1114158, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31333b387e", 1114158, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31333b397e", 1114158, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313340", 1114158, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31335e", 1114158, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31337e", 1114158, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313424", 1114159, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31307e", 1114159, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31317e", 1114159, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31327e", 1114159, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31337e", 1114159, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31347e", 1114159, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31357e", 1114159, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31343b31367e", 1114159, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31343b327e", 1114159, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31343b337e", 1114159, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31343b347e", 1114159, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31343b357e", 1114159, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31343b367e", 1114159, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31343b377e", 1114159, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31343b387e", 1114159, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31343b397e", 1114159, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313440", 1114159, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31345e", 1114159, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31347e", 1114159, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313524", 1114160, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31307e", 1114160, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31317e", 1114160, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31327e", 1114160, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31337e", 1114160, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31347e", 1114160, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31357e", 1114160, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31353b31367e", 1114160, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31353b327e", 1114160, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31353b337e", 1114160, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31353b347e", 1114160, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31353b357e", 1114160, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31353b367e", 1114160, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31353b377e", 1114160, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31353b387e", 1114160, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31353b397e", 1114160, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313540", 1114160, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31355e", 1114160, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31357e", 1114160, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313724", 1114161, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31307e", 1114161, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31317e", 1114161, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31327e", 1114161, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31337e", 1114161, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31347e", 1114161, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31357e", 1114161, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31373b31367e", 1114161, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31373b327e", 1114161, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31373b337e", 1114161, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31373b347e", 1114161, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31373b357e", 1114161, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31373b367e", 1114161, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31373b377e", 1114161, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31373b387e", 1114161, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31373b397e", 1114161, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313740", 1114161, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31375e", 1114161, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31377e", 1114161, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313824", 1114162, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31307e", 1114162, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31317e", 1114162, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31327e", 1114162, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31337e", 1114162, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31347e", 1114162, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31357e", 1114162, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31383b31367e", 1114162, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31383b327e", 1114162, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31383b337e", 1114162, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31383b347e", 1114162, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31383b357e", 1114162, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31383b367e", 1114162, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31383b377e", 1114162, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31383b387e", 1114162, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31383b397e", 1114162, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313840", 1114162, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31385e", 1114162, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31387e", 1114162, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313924", 1114163, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31307e", 1114163, 9, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31317e", 1114163, 10, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31327e", 1114163, 11, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31337e", 1114163, 12, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31347e", 1114163, 13, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31357e", 1114163, 14, "", 0, 0, True))
    entries.append(_ke("1b5b31393b31367e", 1114163, 15, "", 0, 0, True))
    entries.append(_ke("1b5b31393b327e", 1114163, 1, "", 0, 0, True))
    entries.append(_ke("1b5b31393b337e", 1114163, 2, "", 0, 0, True))
    entries.append(_ke("1b5b31393b347e", 1114163, 3, "", 0, 0, True))
    entries.append(_ke("1b5b31393b357e", 1114163, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31393b367e", 1114163, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31393b377e", 1114163, 6, "", 0, 0, True))
    entries.append(_ke("1b5b31393b387e", 1114163, 7, "", 0, 0, True))
    entries.append(_ke("1b5b31393b397e", 1114163, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313940", 1114163, 5, "", 0, 0, True))
    entries.append(_ke("1b5b31395e", 1114163, 4, "", 0, 0, True))
    entries.append(_ke("1b5b31397e", 1114163, 0, "", 0, 0, True))
    entries.append(_ke("1b5b313b313041", 1114113, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313042", 1114114, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313043", 1114115, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313044", 1114116, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313045", 1114117, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313046", 1114125, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313048", 1114124, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313050", 1114156, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313051", 1114157, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313052", 1114158, 9, "", 0, 0, False))
    entries.append(_ke("1b5b313b313053", 1114159, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b31307e", 1114124, 9, "", 0, 0, True))
    entries.append(_ke("1b5b313b313141", 1114113, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313142", 1114114, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313143", 1114115, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313144", 1114116, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313145", 1114117, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313146", 1114125, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313148", 1114124, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313150", 1114156, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313151", 1114157, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313152", 1114158, 10, "", 0, 0, False))
    entries.append(_ke("1b5b313b313153", 1114159, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b31317e", 1114124, 10, "", 0, 0, True))
    entries.append(_ke("1b5b313b313241", 1114113, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313242", 1114114, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313243", 1114115, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313244", 1114116, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313245", 1114117, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313246", 1114125, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313248", 1114124, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313250", 1114156, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313251", 1114157, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313252", 1114158, 11, "", 0, 0, False))
    entries.append(_ke("1b5b313b313253", 1114159, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b31327e", 1114124, 11, "", 0, 0, True))
    entries.append(_ke("1b5b313b313341", 1114113, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313342", 1114114, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313343", 1114115, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313344", 1114116, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313345", 1114117, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313346", 1114125, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313348", 1114124, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313350", 1114156, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313351", 1114157, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313352", 1114158, 12, "", 0, 0, False))
    entries.append(_ke("1b5b313b313353", 1114159, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b31337e", 1114124, 12, "", 0, 0, True))
    entries.append(_ke("1b5b313b313441", 1114113, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313442", 1114114, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313443", 1114115, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313444", 1114116, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313445", 1114117, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313446", 1114125, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313448", 1114124, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313450", 1114156, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313451", 1114157, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313452", 1114158, 13, "", 0, 0, False))
    entries.append(_ke("1b5b313b313453", 1114159, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b31347e", 1114124, 13, "", 0, 0, True))
    entries.append(_ke("1b5b313b313541", 1114113, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313542", 1114114, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313543", 1114115, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313544", 1114116, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313545", 1114117, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313546", 1114125, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313548", 1114124, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313550", 1114156, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313551", 1114157, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313552", 1114158, 14, "", 0, 0, False))
    entries.append(_ke("1b5b313b313553", 1114159, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b31357e", 1114124, 14, "", 0, 0, True))
    entries.append(_ke("1b5b313b313641", 1114113, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313642", 1114114, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313643", 1114115, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313644", 1114116, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313645", 1114117, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313646", 1114125, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313648", 1114124, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313650", 1114156, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313651", 1114157, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b313652", 1114158, 15, "", 0, 0, False))
    entries.append(_ke("1b5b313b313653", 1114159, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b31367e", 1114124, 15, "", 0, 0, True))
    entries.append(_ke("1b5b313b3241", 1114113, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3242", 1114114, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3243", 1114115, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3244", 1114116, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3245", 1114117, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3246", 1114125, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3248", 1114124, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3250", 1114156, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3251", 1114157, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3252", 1114158, 1, "", 0, 0, False))
    entries.append(_ke("1b5b313b3253", 1114159, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b327e", 1114124, 1, "", 0, 0, True))
    entries.append(_ke("1b5b313b3341", 1114113, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3342", 1114114, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3343", 1114115, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3344", 1114116, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3345", 1114117, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3346", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3348", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3350", 1114156, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3351", 1114157, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3352", 1114158, 2, "", 0, 0, False))
    entries.append(_ke("1b5b313b3353", 1114159, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b337e", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b5b313b3441", 1114113, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3442", 1114114, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3443", 1114115, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3444", 1114116, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3445", 1114117, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3446", 1114125, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3448", 1114124, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3450", 1114156, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3451", 1114157, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3452", 1114158, 3, "", 0, 0, False))
    entries.append(_ke("1b5b313b3453", 1114159, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b347e", 1114124, 3, "", 0, 0, True))
    entries.append(_ke("1b5b313b3541", 1114113, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3542", 1114114, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3543", 1114115, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3544", 1114116, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3545", 1114117, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3546", 1114125, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3548", 1114124, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3550", 1114156, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3551", 1114157, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3552", 1114158, 4, "", 0, 0, False))
    entries.append(_ke("1b5b313b3553", 1114159, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b357e", 1114124, 4, "", 0, 0, True))
    entries.append(_ke("1b5b313b3641", 1114113, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3642", 1114114, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3643", 1114115, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3644", 1114116, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3645", 1114117, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3646", 1114125, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3648", 1114124, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3650", 1114156, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3651", 1114157, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3652", 1114158, 5, "", 0, 0, False))
    entries.append(_ke("1b5b313b3653", 1114159, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b367e", 1114124, 5, "", 0, 0, True))
    entries.append(_ke("1b5b313b3741", 1114113, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3742", 1114114, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3743", 1114115, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3744", 1114116, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3745", 1114117, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3746", 1114125, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3748", 1114124, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3750", 1114156, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3751", 1114157, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3752", 1114158, 6, "", 0, 0, False))
    entries.append(_ke("1b5b313b3753", 1114159, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b377e", 1114124, 6, "", 0, 0, True))
    entries.append(_ke("1b5b313b3841", 1114113, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3842", 1114114, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3843", 1114115, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3844", 1114116, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3845", 1114117, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3846", 1114125, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3848", 1114124, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3850", 1114156, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3851", 1114157, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3852", 1114158, 7, "", 0, 0, False))
    entries.append(_ke("1b5b313b3853", 1114159, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b387e", 1114124, 7, "", 0, 0, True))
    entries.append(_ke("1b5b313b3941", 1114113, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3942", 1114114, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3943", 1114115, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3944", 1114116, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3945", 1114117, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3946", 1114125, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3948", 1114124, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3950", 1114156, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3951", 1114157, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b3952", 1114158, 8, "", 0, 0, False))
    entries.append(_ke("1b5b313b3953", 1114159, 8, "", 0, 0, True))
    entries.append(_ke("1b5b313b397e", 1114124, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3140", 1114124, 5, "", 0, 0, True))
    entries.append(_ke("1b5b315e", 1114124, 4, "", 0, 0, True))
    entries.append(_ke("1b5b317e", 1114124, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3224", 1114119, 1, "", 0, 0, True))
    entries.append(_ke("1b5b323024", 1114164, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31307e", 1114164, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31317e", 1114164, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31327e", 1114164, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31337e", 1114164, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31347e", 1114164, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31357e", 1114164, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32303b31367e", 1114164, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32303b327e", 1114164, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32303b337e", 1114164, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32303b347e", 1114164, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32303b357e", 1114164, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32303b367e", 1114164, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32303b377e", 1114164, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32303b387e", 1114164, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32303b397e", 1114164, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323040", 1114164, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32305e", 1114164, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32307e", 1114164, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323124", 1114165, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31307e", 1114165, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31317e", 1114165, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31327e", 1114165, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31337e", 1114165, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31347e", 1114165, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31357e", 1114165, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32313b31367e", 1114165, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32313b327e", 1114165, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32313b337e", 1114165, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32313b347e", 1114165, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32313b357e", 1114165, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32313b367e", 1114165, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32313b377e", 1114165, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32313b387e", 1114165, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32313b397e", 1114165, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323140", 1114165, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32315e", 1114165, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32317e", 1114165, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323324", 1114166, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31307e", 1114166, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31317e", 1114166, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31327e", 1114166, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31337e", 1114166, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31347e", 1114166, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31357e", 1114166, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32333b31367e", 1114166, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32333b327e", 1114166, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32333b337e", 1114166, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32333b347e", 1114166, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32333b357e", 1114166, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32333b367e", 1114166, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32333b377e", 1114166, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32333b387e", 1114166, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32333b397e", 1114166, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323340", 1114166, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32335e", 1114166, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32337e", 1114166, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323424", 1114167, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31307e", 1114167, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31317e", 1114167, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31327e", 1114167, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31337e", 1114167, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31347e", 1114167, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31357e", 1114167, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32343b31367e", 1114167, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32343b327e", 1114167, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32343b337e", 1114167, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32343b347e", 1114167, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32343b357e", 1114167, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32343b367e", 1114167, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32343b377e", 1114167, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32343b387e", 1114167, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32343b397e", 1114167, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323440", 1114167, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32345e", 1114167, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32347e", 1114167, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323524", 1114168, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31307e", 1114168, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31317e", 1114168, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31327e", 1114168, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31337e", 1114168, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31347e", 1114168, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31357e", 1114168, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32353b31367e", 1114168, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32353b327e", 1114168, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32353b337e", 1114168, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32353b347e", 1114168, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32353b357e", 1114168, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32353b367e", 1114168, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32353b377e", 1114168, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32353b387e", 1114168, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32353b397e", 1114168, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323540", 1114168, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32355e", 1114168, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32357e", 1114168, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323624", 1114169, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31307e", 1114169, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31317e", 1114169, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31327e", 1114169, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31337e", 1114169, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31347e", 1114169, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31357e", 1114169, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32363b31367e", 1114169, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32363b327e", 1114169, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32363b337e", 1114169, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32363b347e", 1114169, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32363b357e", 1114169, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32363b367e", 1114169, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32363b377e", 1114169, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32363b387e", 1114169, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32363b397e", 1114169, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323640", 1114169, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32365e", 1114169, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32367e", 1114169, 0, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31303b3132377e", 127, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31303b31337e", 13, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31303b32377e", 27, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31303b387e", 127, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31303b397e", 9, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31313b3132377e", 127, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31313b31337e", 13, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31313b32377e", 27, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31313b387e", 127, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31313b397e", 9, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31323b3132377e", 127, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31323b31337e", 13, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31323b32377e", 27, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31323b387e", 127, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31323b397e", 9, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31333b3132377e", 127, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31333b31337e", 13, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31333b32377e", 27, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31333b387e", 127, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31333b397e", 9, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31343b3132377e", 127, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31343b31337e", 13, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31343b32377e", 27, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31343b387e", 127, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31343b397e", 9, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31353b3132377e", 127, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31353b31337e", 13, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31353b32377e", 27, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31353b387e", 127, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31353b397e", 9, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31363b3132377e", 127, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31363b31337e", 13, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31363b32377e", 27, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31363b387e", 127, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32373b31363b397e", 9, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32373b323b3132377e", 127, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32373b323b31337e", 13, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32373b323b32377e", 27, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32373b323b387e", 127, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32373b323b397e", 9, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32373b333b3132377e", 127, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32373b333b31337e", 13, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32373b333b32377e", 27, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32373b333b387e", 127, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32373b333b397e", 9, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32373b343b3132377e", 127, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32373b343b31337e", 13, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32373b343b32377e", 27, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32373b343b387e", 127, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32373b343b397e", 9, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32373b353b3132377e", 127, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32373b353b31337e", 13, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32373b353b32377e", 27, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32373b353b387e", 127, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32373b353b397e", 9, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32373b363b3132377e", 127, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32373b363b31337e", 13, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32373b363b32377e", 27, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32373b363b387e", 127, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32373b363b397e", 9, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32373b373b3132377e", 127, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32373b373b31337e", 13, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32373b373b32377e", 27, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32373b373b387e", 127, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32373b373b397e", 9, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32373b383b3132377e", 127, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32373b383b31337e", 13, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32373b383b32377e", 27, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32373b383b387e", 127, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32373b383b397e", 9, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32373b393b3132377e", 127, 8, "", 0, 0, True))
    entries.append(_ke("1b5b32373b393b31337e", 13, 8, "", 0, 0, True))
    entries.append(_ke("1b5b32373b393b32377e", 27, 8, "", 0, 0, True))
    entries.append(_ke("1b5b32373b393b387e", 127, 8, "", 0, 0, True))
    entries.append(_ke("1b5b32373b393b397e", 9, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323824", 1114170, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31307e", 1114170, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31317e", 1114170, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31327e", 1114170, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31337e", 1114170, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31347e", 1114170, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31357e", 1114170, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32383b31367e", 1114170, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32383b327e", 1114170, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32383b337e", 1114170, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32383b347e", 1114170, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32383b357e", 1114170, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32383b367e", 1114170, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32383b377e", 1114170, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32383b387e", 1114170, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32383b397e", 1114170, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323840", 1114170, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32385e", 1114170, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32387e", 1114170, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323924", 1114171, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31307e", 1114171, 9, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31317e", 1114171, 10, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31327e", 1114171, 11, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31337e", 1114171, 12, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31347e", 1114171, 13, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31357e", 1114171, 14, "", 0, 0, True))
    entries.append(_ke("1b5b32393b31367e", 1114171, 15, "", 0, 0, True))
    entries.append(_ke("1b5b32393b327e", 1114171, 1, "", 0, 0, True))
    entries.append(_ke("1b5b32393b337e", 1114171, 2, "", 0, 0, True))
    entries.append(_ke("1b5b32393b347e", 1114171, 3, "", 0, 0, True))
    entries.append(_ke("1b5b32393b357e", 1114171, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32393b367e", 1114171, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32393b377e", 1114171, 6, "", 0, 0, True))
    entries.append(_ke("1b5b32393b387e", 1114171, 7, "", 0, 0, True))
    entries.append(_ke("1b5b32393b397e", 1114171, 8, "", 0, 0, True))
    entries.append(_ke("1b5b323940", 1114171, 5, "", 0, 0, True))
    entries.append(_ke("1b5b32395e", 1114171, 4, "", 0, 0, True))
    entries.append(_ke("1b5b32397e", 1114171, 0, "", 0, 0, True))
    entries.append(_ke("1b5b323b31307e", 1114119, 9, "", 0, 0, True))
    entries.append(_ke("1b5b323b31317e", 1114119, 10, "", 0, 0, True))
    entries.append(_ke("1b5b323b31327e", 1114119, 11, "", 0, 0, True))
    entries.append(_ke("1b5b323b31337e", 1114119, 12, "", 0, 0, True))
    entries.append(_ke("1b5b323b31347e", 1114119, 13, "", 0, 0, True))
    entries.append(_ke("1b5b323b31357e", 1114119, 14, "", 0, 0, True))
    entries.append(_ke("1b5b323b31367e", 1114119, 15, "", 0, 0, True))
    entries.append(_ke("1b5b323b327e", 1114119, 1, "", 0, 0, True))
    entries.append(_ke("1b5b323b337e", 1114119, 2, "", 0, 0, True))
    entries.append(_ke("1b5b323b347e", 1114119, 3, "", 0, 0, True))
    entries.append(_ke("1b5b323b357e", 1114119, 4, "", 0, 0, True))
    entries.append(_ke("1b5b323b367e", 1114119, 5, "", 0, 0, True))
    entries.append(_ke("1b5b323b377e", 1114119, 6, "", 0, 0, True))
    entries.append(_ke("1b5b323b387e", 1114119, 7, "", 0, 0, True))
    entries.append(_ke("1b5b323b397e", 1114119, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3240", 1114119, 5, "", 0, 0, True))
    entries.append(_ke("1b5b325e", 1114119, 4, "", 0, 0, True))
    entries.append(_ke("1b5b327e", 1114119, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3324", 1114120, 1, "", 0, 0, True))
    entries.append(_ke("1b5b333124", 1114172, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31307e", 1114172, 9, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31317e", 1114172, 10, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31327e", 1114172, 11, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31337e", 1114172, 12, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31347e", 1114172, 13, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31357e", 1114172, 14, "", 0, 0, True))
    entries.append(_ke("1b5b33313b31367e", 1114172, 15, "", 0, 0, True))
    entries.append(_ke("1b5b33313b327e", 1114172, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33313b337e", 1114172, 2, "", 0, 0, True))
    entries.append(_ke("1b5b33313b347e", 1114172, 3, "", 0, 0, True))
    entries.append(_ke("1b5b33313b357e", 1114172, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33313b367e", 1114172, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33313b377e", 1114172, 6, "", 0, 0, True))
    entries.append(_ke("1b5b33313b387e", 1114172, 7, "", 0, 0, True))
    entries.append(_ke("1b5b33313b397e", 1114172, 8, "", 0, 0, True))
    entries.append(_ke("1b5b333140", 1114172, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33315e", 1114172, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33317e", 1114172, 0, "", 0, 0, True))
    entries.append(_ke("1b5b333224", 1114173, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31307e", 1114173, 9, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31317e", 1114173, 10, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31327e", 1114173, 11, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31337e", 1114173, 12, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31347e", 1114173, 13, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31357e", 1114173, 14, "", 0, 0, True))
    entries.append(_ke("1b5b33323b31367e", 1114173, 15, "", 0, 0, True))
    entries.append(_ke("1b5b33323b327e", 1114173, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33323b337e", 1114173, 2, "", 0, 0, True))
    entries.append(_ke("1b5b33323b347e", 1114173, 3, "", 0, 0, True))
    entries.append(_ke("1b5b33323b357e", 1114173, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33323b367e", 1114173, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33323b377e", 1114173, 6, "", 0, 0, True))
    entries.append(_ke("1b5b33323b387e", 1114173, 7, "", 0, 0, True))
    entries.append(_ke("1b5b33323b397e", 1114173, 8, "", 0, 0, True))
    entries.append(_ke("1b5b333240", 1114173, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33325e", 1114173, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33327e", 1114173, 0, "", 0, 0, True))
    entries.append(_ke("1b5b333324", 1114174, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31307e", 1114174, 9, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31317e", 1114174, 10, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31327e", 1114174, 11, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31337e", 1114174, 12, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31347e", 1114174, 13, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31357e", 1114174, 14, "", 0, 0, True))
    entries.append(_ke("1b5b33333b31367e", 1114174, 15, "", 0, 0, True))
    entries.append(_ke("1b5b33333b327e", 1114174, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33333b337e", 1114174, 2, "", 0, 0, True))
    entries.append(_ke("1b5b33333b347e", 1114174, 3, "", 0, 0, True))
    entries.append(_ke("1b5b33333b357e", 1114174, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33333b367e", 1114174, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33333b377e", 1114174, 6, "", 0, 0, True))
    entries.append(_ke("1b5b33333b387e", 1114174, 7, "", 0, 0, True))
    entries.append(_ke("1b5b33333b397e", 1114174, 8, "", 0, 0, True))
    entries.append(_ke("1b5b333340", 1114174, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33335e", 1114174, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33337e", 1114174, 0, "", 0, 0, True))
    entries.append(_ke("1b5b333424", 1114175, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31307e", 1114175, 9, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31317e", 1114175, 10, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31327e", 1114175, 11, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31337e", 1114175, 12, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31347e", 1114175, 13, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31357e", 1114175, 14, "", 0, 0, True))
    entries.append(_ke("1b5b33343b31367e", 1114175, 15, "", 0, 0, True))
    entries.append(_ke("1b5b33343b327e", 1114175, 1, "", 0, 0, True))
    entries.append(_ke("1b5b33343b337e", 1114175, 2, "", 0, 0, True))
    entries.append(_ke("1b5b33343b347e", 1114175, 3, "", 0, 0, True))
    entries.append(_ke("1b5b33343b357e", 1114175, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33343b367e", 1114175, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33343b377e", 1114175, 6, "", 0, 0, True))
    entries.append(_ke("1b5b33343b387e", 1114175, 7, "", 0, 0, True))
    entries.append(_ke("1b5b33343b397e", 1114175, 8, "", 0, 0, True))
    entries.append(_ke("1b5b333440", 1114175, 5, "", 0, 0, True))
    entries.append(_ke("1b5b33345e", 1114175, 4, "", 0, 0, True))
    entries.append(_ke("1b5b33347e", 1114175, 0, "", 0, 0, True))
    entries.append(_ke("1b5b333b31307e", 1114120, 9, "", 0, 0, True))
    entries.append(_ke("1b5b333b31317e", 1114120, 10, "", 0, 0, True))
    entries.append(_ke("1b5b333b31327e", 1114120, 11, "", 0, 0, True))
    entries.append(_ke("1b5b333b31337e", 1114120, 12, "", 0, 0, True))
    entries.append(_ke("1b5b333b31347e", 1114120, 13, "", 0, 0, True))
    entries.append(_ke("1b5b333b31357e", 1114120, 14, "", 0, 0, True))
    entries.append(_ke("1b5b333b31367e", 1114120, 15, "", 0, 0, True))
    entries.append(_ke("1b5b333b327e", 1114120, 1, "", 0, 0, True))
    entries.append(_ke("1b5b333b337e", 1114120, 2, "", 0, 0, True))
    entries.append(_ke("1b5b333b347e", 1114120, 3, "", 0, 0, True))
    entries.append(_ke("1b5b333b357e", 1114120, 4, "", 0, 0, True))
    entries.append(_ke("1b5b333b367e", 1114120, 5, "", 0, 0, True))
    entries.append(_ke("1b5b333b377e", 1114120, 6, "", 0, 0, True))
    entries.append(_ke("1b5b333b387e", 1114120, 7, "", 0, 0, True))
    entries.append(_ke("1b5b333b397e", 1114120, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3340", 1114120, 5, "", 0, 0, True))
    entries.append(_ke("1b5b335e", 1114120, 4, "", 0, 0, True))
    entries.append(_ke("1b5b337e", 1114120, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3424", 1114125, 1, "", 0, 0, True))
    entries.append(_ke("1b5b343b31307e", 1114125, 9, "", 0, 0, True))
    entries.append(_ke("1b5b343b31317e", 1114125, 10, "", 0, 0, True))
    entries.append(_ke("1b5b343b31327e", 1114125, 11, "", 0, 0, True))
    entries.append(_ke("1b5b343b31337e", 1114125, 12, "", 0, 0, True))
    entries.append(_ke("1b5b343b31347e", 1114125, 13, "", 0, 0, True))
    entries.append(_ke("1b5b343b31357e", 1114125, 14, "", 0, 0, True))
    entries.append(_ke("1b5b343b31367e", 1114125, 15, "", 0, 0, True))
    entries.append(_ke("1b5b343b327e", 1114125, 1, "", 0, 0, True))
    entries.append(_ke("1b5b343b337e", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b5b343b347e", 1114125, 3, "", 0, 0, True))
    entries.append(_ke("1b5b343b357e", 1114125, 4, "", 0, 0, True))
    entries.append(_ke("1b5b343b367e", 1114125, 5, "", 0, 0, True))
    entries.append(_ke("1b5b343b377e", 1114125, 6, "", 0, 0, True))
    entries.append(_ke("1b5b343b387e", 1114125, 7, "", 0, 0, True))
    entries.append(_ke("1b5b343b397e", 1114125, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3440", 1114125, 5, "", 0, 0, True))
    entries.append(_ke("1b5b345e", 1114125, 4, "", 0, 0, True))
    entries.append(_ke("1b5b347e", 1114125, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3524", 1114122, 1, "", 0, 0, True))
    entries.append(_ke("1b5b353b31307e", 1114122, 9, "", 0, 0, True))
    entries.append(_ke("1b5b353b31317e", 1114122, 10, "", 0, 0, True))
    entries.append(_ke("1b5b353b31327e", 1114122, 11, "", 0, 0, True))
    entries.append(_ke("1b5b353b31337e", 1114122, 12, "", 0, 0, True))
    entries.append(_ke("1b5b353b31347e", 1114122, 13, "", 0, 0, True))
    entries.append(_ke("1b5b353b31357e", 1114122, 14, "", 0, 0, True))
    entries.append(_ke("1b5b353b31367e", 1114122, 15, "", 0, 0, True))
    entries.append(_ke("1b5b353b327e", 1114122, 1, "", 0, 0, True))
    entries.append(_ke("1b5b353b337e", 1114122, 2, "", 0, 0, True))
    entries.append(_ke("1b5b353b347e", 1114122, 3, "", 0, 0, True))
    entries.append(_ke("1b5b353b357e", 1114122, 4, "", 0, 0, True))
    entries.append(_ke("1b5b353b367e", 1114122, 5, "", 0, 0, True))
    entries.append(_ke("1b5b353b377e", 1114122, 6, "", 0, 0, True))
    entries.append(_ke("1b5b353b387e", 1114122, 7, "", 0, 0, True))
    entries.append(_ke("1b5b353b397e", 1114122, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3540", 1114122, 5, "", 0, 0, True))
    entries.append(_ke("1b5b355e", 1114122, 4, "", 0, 0, True))
    entries.append(_ke("1b5b357e", 1114122, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3624", 1114123, 1, "", 0, 0, True))
    entries.append(_ke("1b5b363b31307e", 1114123, 9, "", 0, 0, True))
    entries.append(_ke("1b5b363b31317e", 1114123, 10, "", 0, 0, True))
    entries.append(_ke("1b5b363b31327e", 1114123, 11, "", 0, 0, True))
    entries.append(_ke("1b5b363b31337e", 1114123, 12, "", 0, 0, True))
    entries.append(_ke("1b5b363b31347e", 1114123, 13, "", 0, 0, True))
    entries.append(_ke("1b5b363b31357e", 1114123, 14, "", 0, 0, True))
    entries.append(_ke("1b5b363b31367e", 1114123, 15, "", 0, 0, True))
    entries.append(_ke("1b5b363b327e", 1114123, 1, "", 0, 0, True))
    entries.append(_ke("1b5b363b337e", 1114123, 2, "", 0, 0, True))
    entries.append(_ke("1b5b363b347e", 1114123, 3, "", 0, 0, True))
    entries.append(_ke("1b5b363b357e", 1114123, 4, "", 0, 0, True))
    entries.append(_ke("1b5b363b367e", 1114123, 5, "", 0, 0, True))
    entries.append(_ke("1b5b363b377e", 1114123, 6, "", 0, 0, True))
    entries.append(_ke("1b5b363b387e", 1114123, 7, "", 0, 0, True))
    entries.append(_ke("1b5b363b397e", 1114123, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3640", 1114123, 5, "", 0, 0, True))
    entries.append(_ke("1b5b365e", 1114123, 4, "", 0, 0, True))
    entries.append(_ke("1b5b367e", 1114123, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3724", 1114124, 1, "", 0, 0, True))
    entries.append(_ke("1b5b373b31307e", 1114124, 9, "", 0, 0, True))
    entries.append(_ke("1b5b373b31317e", 1114124, 10, "", 0, 0, True))
    entries.append(_ke("1b5b373b31327e", 1114124, 11, "", 0, 0, True))
    entries.append(_ke("1b5b373b31337e", 1114124, 12, "", 0, 0, True))
    entries.append(_ke("1b5b373b31347e", 1114124, 13, "", 0, 0, True))
    entries.append(_ke("1b5b373b31357e", 1114124, 14, "", 0, 0, True))
    entries.append(_ke("1b5b373b31367e", 1114124, 15, "", 0, 0, True))
    entries.append(_ke("1b5b373b327e", 1114124, 1, "", 0, 0, True))
    entries.append(_ke("1b5b373b337e", 1114124, 2, "", 0, 0, True))
    entries.append(_ke("1b5b373b347e", 1114124, 3, "", 0, 0, True))
    entries.append(_ke("1b5b373b357e", 1114124, 4, "", 0, 0, True))
    entries.append(_ke("1b5b373b367e", 1114124, 5, "", 0, 0, True))
    entries.append(_ke("1b5b373b377e", 1114124, 6, "", 0, 0, True))
    entries.append(_ke("1b5b373b387e", 1114124, 7, "", 0, 0, True))
    entries.append(_ke("1b5b373b397e", 1114124, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3740", 1114124, 5, "", 0, 0, True))
    entries.append(_ke("1b5b375e", 1114124, 4, "", 0, 0, True))
    entries.append(_ke("1b5b377e", 1114124, 0, "", 0, 0, True))
    entries.append(_ke("1b5b3824", 1114125, 1, "", 0, 0, True))
    entries.append(_ke("1b5b383b31307e", 1114125, 9, "", 0, 0, True))
    entries.append(_ke("1b5b383b31317e", 1114125, 10, "", 0, 0, True))
    entries.append(_ke("1b5b383b31327e", 1114125, 11, "", 0, 0, True))
    entries.append(_ke("1b5b383b31337e", 1114125, 12, "", 0, 0, True))
    entries.append(_ke("1b5b383b31347e", 1114125, 13, "", 0, 0, True))
    entries.append(_ke("1b5b383b31357e", 1114125, 14, "", 0, 0, True))
    entries.append(_ke("1b5b383b31367e", 1114125, 15, "", 0, 0, True))
    entries.append(_ke("1b5b383b327e", 1114125, 1, "", 0, 0, True))
    entries.append(_ke("1b5b383b337e", 1114125, 2, "", 0, 0, True))
    entries.append(_ke("1b5b383b347e", 1114125, 3, "", 0, 0, True))
    entries.append(_ke("1b5b383b357e", 1114125, 4, "", 0, 0, True))
    entries.append(_ke("1b5b383b367e", 1114125, 5, "", 0, 0, True))
    entries.append(_ke("1b5b383b377e", 1114125, 6, "", 0, 0, True))
    entries.append(_ke("1b5b383b387e", 1114125, 7, "", 0, 0, True))
    entries.append(_ke("1b5b383b397e", 1114125, 8, "", 0, 0, True))
    entries.append(_ke("1b5b3840", 1114125, 5, "", 0, 0, True))
    entries.append(_ke("1b5b385e", 1114125, 4, "", 0, 0, True))
    entries.append(_ke("1b5b387e", 1114125, 0, "", 0, 0, True))
    entries.append(_ke("1b5b41", 1114113, 0, "", 0, 0, True))
    entries.append(_ke("1b5b42", 1114114, 0, "", 0, 0, True))
    entries.append(_ke("1b5b43", 1114115, 0, "", 0, 0, True))
    entries.append(_ke("1b5b44", 1114116, 0, "", 0, 0, True))
    entries.append(_ke("1b5b45", 1114117, 0, "", 0, 0, True))
    entries.append(_ke("1b5b46", 1114125, 0, "", 0, 0, True))
    entries.append(_ke("1b5b48", 1114124, 0, "", 0, 0, True))
    entries.append(_ke("1b5b50", 1114156, 0, "", 0, 0, True))
    entries.append(_ke("1b5b51", 1114157, 0, "", 0, 0, True))
    entries.append(_ke("1b5b52", 1114158, 0, "", 0, 0, True))
    entries.append(_ke("1b5b53", 1114159, 0, "", 0, 0, True))
    entries.append(_ke("1b5b5a", 9, 1, "", 0, 0, True))
    entries.append(_ke("1b5b61", 1114113, 1, "", 0, 0, True))
    entries.append(_ke("1b5b62", 1114114, 1, "", 0, 0, True))
    entries.append(_ke("1b5b63", 1114115, 1, "", 0, 0, True))
    entries.append(_ke("1b5b64", 1114116, 1, "", 0, 0, True))
    entries.append(_ke("1b7f", 127, 2, "", 0, 0, True))
    entries.append(_ke("1c", 92, 4, "", 0, 0, True))
    entries.append(_ke("1d", 93, 4, "", 0, 0, True))
    entries.append(_ke("1e", 94, 4, "", 0, 0, True))
    entries.append(_ke("1f", 95, 4, "", 0, 0, True))
    entries.append(_ke("20", 32, 0, " ", 0, 0, True))
    entries.append(_ke("7f", 127, 0, "", 0, 0, True))
    return entries^


struct W13KeyChange(Copyable, Movable):
    var seq: String
    var from_code: Int
    var from_mod: Int
    var to_code: Int
    var to_mod: Int

    def __init__(out self, seq: String, fc: Int, fm: Int, tc: Int, tm: Int):
        self.seq = seq
        self.from_code = fc
        self.from_mod = fm
        self.to_code = tc
        self.to_mod = tm


def _kc(seq: String, fc: Int, fm: Int, tc: Int, tm: Int) -> W13KeyChange:
    return W13KeyChange(seq, fc, fm, tc, tm)


struct W13FlagDiff(Copyable, Movable):
    var flags: String
    var bits: Int
    var count: Int
    var added: Int
    var removed: Int
    var changed: List[W13KeyChange]

    def __init__(
        out self,
        flags: String,
        bits: Int,
        count: Int,
        added: Int,
        removed: Int,
        changed: List[W13KeyChange],
    ):
        self.flags = flags
        self.bits = bits
        self.count = count
        self.added = added
        self.removed = removed
        self.changed = changed.copy()


def w13_keytable_flag_diffs() raises -> List[W13FlagDiff]:
    """keytable/legacy_flag_diffs.json: how each flag changes the default table."""
    var diffs = List[W13FlagDiff]()
    diffs.append(
        W13FlagDiff(
            "ctrl_at",
            1,
            1320,
            0,
            0,
            _kclist(_kc("00", 32, 4, 64, 4), _kc("1b00", 32, 6, 64, 6)),
        )
    )
    diffs.append(
        W13FlagDiff(
            "ctrl_i",
            2,
            1320,
            0,
            0,
            _kclist(_kc("09", 9, 0, 105, 4), _kc("1b09", 9, 2, 105, 6)),
        )
    )
    diffs.append(
        W13FlagDiff(
            "ctrl_m",
            4,
            1320,
            0,
            0,
            _kclist(_kc("0d", 13, 0, 109, 4), _kc("1b0d", 13, 2, 109, 6)),
        )
    )
    diffs.append(
        W13FlagDiff(
            "ctrl_open_bracket",
            8,
            1320,
            0,
            0,
            _kclist(_kc("1b", 27, 0, 91, 4), _kc("1b1b", 27, 2, 91, 6)),
        )
    )
    diffs.append(
        W13FlagDiff(
            "backspace",
            16,
            1320,
            0,
            0,
            _kclist(_kc("1b7f", 127, 2, 1114120, 2), _kc("7f", 127, 0, 1114120, 0)),
        )
    )
    diffs.append(
        W13FlagDiff(
            "find",
            32,
            1320,
            0,
            0,
            _kclist(
                _kc("1b1b5b3124", 1114124, 3, 1114118, 3),
                _kc("1b1b5b3140", 1114124, 7, 1114118, 7),
                _kc("1b1b5b315e", 1114124, 6, 1114118, 6),
                _kc("1b1b5b317e", 1114124, 2, 1114118, 2),
                _kc("1b5b3124", 1114124, 1, 1114118, 1),
                _kc("1b5b313b31307e", 1114124, 9, 1114118, 9),
                _kc("1b5b313b31317e", 1114124, 10, 1114118, 10),
                _kc("1b5b313b31327e", 1114124, 11, 1114118, 11),
                _kc("1b5b313b31337e", 1114124, 12, 1114118, 12),
                _kc("1b5b313b31347e", 1114124, 13, 1114118, 13),
                _kc("1b5b313b31357e", 1114124, 14, 1114118, 14),
                _kc("1b5b313b31367e", 1114124, 15, 1114118, 15),
                _kc("1b5b313b327e", 1114124, 1, 1114118, 1),
                _kc("1b5b313b337e", 1114124, 2, 1114118, 2),
                _kc("1b5b313b347e", 1114124, 3, 1114118, 3),
                _kc("1b5b313b357e", 1114124, 4, 1114118, 4),
                _kc("1b5b313b367e", 1114124, 5, 1114118, 5),
                _kc("1b5b313b377e", 1114124, 6, 1114118, 6),
                _kc("1b5b313b387e", 1114124, 7, 1114118, 7),
                _kc("1b5b313b397e", 1114124, 8, 1114118, 8),
                _kc("1b5b3140", 1114124, 5, 1114118, 5),
                _kc("1b5b315e", 1114124, 4, 1114118, 4),
                _kc("1b5b317e", 1114124, 0, 1114118, 0),
            ),
        )
    )
    diffs.append(
        W13FlagDiff(
            "select",
            64,
            1320,
            0,
            0,
            _kclist(
                _kc("1b1b5b3424", 1114125, 3, 1114121, 3),
                _kc("1b1b5b3440", 1114125, 7, 1114121, 7),
                _kc("1b1b5b345e", 1114125, 6, 1114121, 6),
                _kc("1b1b5b347e", 1114125, 2, 1114121, 2),
                _kc("1b5b3424", 1114125, 1, 1114121, 1),
                _kc("1b5b343b31307e", 1114125, 9, 1114121, 9),
                _kc("1b5b343b31317e", 1114125, 10, 1114121, 10),
                _kc("1b5b343b31327e", 1114125, 11, 1114121, 11),
                _kc("1b5b343b31337e", 1114125, 12, 1114121, 12),
                _kc("1b5b343b31347e", 1114125, 13, 1114121, 13),
                _kc("1b5b343b31357e", 1114125, 14, 1114121, 14),
                _kc("1b5b343b31367e", 1114125, 15, 1114121, 15),
                _kc("1b5b343b327e", 1114125, 1, 1114121, 1),
                _kc("1b5b343b337e", 1114125, 2, 1114121, 2),
                _kc("1b5b343b347e", 1114125, 3, 1114121, 3),
                _kc("1b5b343b357e", 1114125, 4, 1114121, 4),
                _kc("1b5b343b367e", 1114125, 5, 1114121, 5),
                _kc("1b5b343b377e", 1114125, 6, 1114121, 6),
                _kc("1b5b343b387e", 1114125, 7, 1114121, 7),
                _kc("1b5b343b397e", 1114125, 8, 1114121, 8),
                _kc("1b5b3440", 1114125, 5, 1114121, 5),
                _kc("1b5b345e", 1114125, 4, 1114121, 4),
                _kc("1b5b347e", 1114125, 0, 1114121, 0),
            ),
        )
    )
    diffs.append(W13FlagDiff("fkeys", 128, 1320, 0, 0, _kclist()))
    return diffs^


def _kclist(*changes: W13KeyChange) -> List[W13KeyChange]:
    var out = List[W13KeyChange]()
    for c in changes:
        out.append(c.copy())
    return out^


struct W13SplitStep(Copyable, Movable):
    var op: Int  # 0 feed, 1 timeout/eof flush
    var bytes_hex: String  # empty for flush ops
    var n: Int
    var events: List[W13Ev]
    var buffered_hex: String
    var compare_events: Bool

    def __init__(
        out self,
        op: Int,
        bytes_hex: String,
        n: Int,
        events: List[W13Ev],
        buffered_hex: String,
        compare_events: Bool,
    ):
        self.op = op
        self.bytes_hex = bytes_hex
        self.n = n
        self.events = events.copy()
        self.buffered_hex = buffered_hex
        self.compare_events = compare_events


struct W13SplitCase(Copyable, Movable):
    var name: String
    var steps: List[W13SplitStep]

    def __init__(out self, name: String, steps: List[W13SplitStep]):
        self.name = name
        self.steps = steps.copy()


def _sstep(
    op: Int,
    bytes_hex: String,
    n: Int,
    events: List[W13Ev],
    buffered_hex: String,
    compare_events: Bool,
) -> W13SplitStep:
    return W13SplitStep(op, bytes_hex, n, events, buffered_hex, compare_events)


def w13_split_read_cases() raises -> List[W13SplitCase]:
    """scan/split_reads.json: chunked feeds and escape-timeout flushes through one scanner.
    """
    var cases = List[W13SplitCase]()
    cases.append(
        W13SplitCase(
            "ESC then [A",
            _slist(
                _sstep(0, "1b", 0, _evlist(), "1b", True),
                _sstep(
                    0,
                    "5b41",
                    3,
                    _evlist(_ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up")),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC then timeout then [A",
            _slist(
                _sstep(0, "1b", 0, _evlist(), "1b", True),
                _sstep(
                    1,
                    "",
                    1,
                    _evlist(_ev_key(1, 27, 0, "", 0, 0, False, "esc", "esc")),
                    "",
                    True,
                ),
                _sstep(
                    0,
                    "5b41",
                    2,
                    _evlist(
                        _ev_key(1, 91, 0, "[", 0, 0, False, "[", "["),
                        _ev_key(1, 97, 1, "A", 65, 0, False, "A", "shift+a"),
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "CSI split mid-params",
            _slist(
                _sstep(0, "1b5b313b", 0, _evlist(), "1b5b313b", True),
                _sstep(
                    0,
                    "3541",
                    6,
                    _evlist(
                        _ev_key(1, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up")
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "CSI prefix then timeout",
            _slist(
                _sstep(0, "1b5b", 0, _evlist(), "1b5b", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(_ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+[")),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "CSI partial then timeout",
            _slist(
                _sstep(0, "1b5b313b35", 0, _evlist(), "1b5b313b35", True),
                _sstep(1, "", 5, _evlist(_ev_unk(0, "1b5b313b35")), "", True),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "SS3 prefix then timeout",
            _slist(
                _sstep(0, "1b4f", 0, _evlist(), "1b4f", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(
                        _ev_key(
                            1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o"
                        )
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "OSC split",
            _slist(
                _sstep(
                    0,
                    "1b5d31313b7267623a303030302f",
                    0,
                    _evlist(),
                    "1b5d31313b7267623a303030302f",
                    True,
                ),
                _sstep(0, "303030302f3030303007", 24, _evlist(_ev(-1)), "", False),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "OSC unterminated then timeout",
            _slist(
                _sstep(
                    0,
                    "1b5d31313b7267623a303030302f30303030",
                    0,
                    _evlist(),
                    "1b5d31313b7267623a303030302f30303030",
                    True,
                ),
                _sstep(
                    1,
                    "",
                    18,
                    _evlist(_ev_unk(0, "1b5d31313b7267623a303030302f30303030")),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "DCS split at ST",
            _slist(
                _sstep(
                    0,
                    "1b503e7c6b6974747928302e3336291b",
                    16,
                    _evlist(_ev(-1)),
                    "",
                    False,
                ),
                _sstep(
                    0,
                    "5c",
                    1,
                    _evlist(_ev_key(1, 92, 0, "\\", 0, 0, False, "\\", "\\")),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "SGR mouse split",
            _slist(
                _sstep(0, "1b5b3c303b31", 0, _evlist(), "1b5b3c303b31", True),
                _sstep(0, "303b354d", 10, _evlist(_ev(-1)), "", False),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "X10 mouse split",
            _slist(
                _sstep(0, "1b5b4d", 3, _evlist(_ev_unk(1, "1b5b4d")), "", True),
                _sstep(
                    0,
                    "202a25",
                    3,
                    _evlist(
                        _ev_key(1, 32, 0, " ", 0, 0, False, "space", "space"),
                        _ev_key(1, 42, 0, "*", 0, 0, False, "*", "*"),
                        _ev_key(1, 37, 0, "%", 0, 0, False, "%", "%"),
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "text then ESC then letter",
            _slist(
                _sstep(
                    0,
                    "61621b",
                    2,
                    _evlist(
                        _ev_key(1, 97, 0, "a", 0, 0, False, "a", "a"),
                        _ev_key(1, 98, 0, "b", 0, 0, False, "b", "b"),
                    ),
                    "1b",
                    True,
                ),
                _sstep(0, "63", 0, _evlist(), "1b63", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(_ev_key(1, 99, 2, "", 0, 0, False, "alt+c", "alt+c")),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC ESC split",
            _slist(
                _sstep(0, "1b", 0, _evlist(), "1b", True),
                _sstep(0, "1b", 0, _evlist(), "1b1b", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(_ev_key(1, 27, 2, "", 0, 0, False, "alt+esc", "alt+esc")),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC [ then timeout is alt+[",
            _slist(
                _sstep(0, "1b5b", 0, _evlist(), "1b5b", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(_ev_key(1, 91, 2, "", 0, 0, False, "alt+[", "alt+[")),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC O then timeout is alt+shift+o",
            _slist(
                _sstep(0, "1b4f", 0, _evlist(), "1b4f", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(
                        _ev_key(
                            1, 111, 3, "", 0, 0, False, "alt+shift+o", "alt+shift+o"
                        )
                    ),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC P then timeout",
            _slist(
                _sstep(0, "1b50", 0, _evlist(), "1b50", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(
                        _ev_key(
                            1, 112, 3, "", 0, 0, False, "alt+shift+p", "alt+shift+p"
                        )
                    ),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC ] then timeout",
            _slist(
                _sstep(0, "1b5d", 0, _evlist(), "1b5d", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(_ev_key(1, 93, 2, "", 0, 0, False, "alt+]", "alt+]")),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "ESC _ then timeout",
            _slist(
                _sstep(0, "1b5f", 0, _evlist(), "1b5f", True),
                _sstep(
                    1,
                    "",
                    2,
                    _evlist(_ev_key(1, 95, 2, "", 0, 0, False, "alt+_", "alt+_")),
                    "",
                    True,
                ),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "UTF-8 split",
            _slist(
                _sstep(0, "e298", 0, _evlist(), "e298", True),
                _sstep(
                    0,
                    "83",
                    3,
                    _evlist(
                        _ev_key(1, 9731, 0, "\u2603", 0, 0, False, "\u2603", "\u2603")
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "grapheme split across reads",
            _slist(
                _sstep(
                    0,
                    "f09f91a8e2808d",
                    7,
                    _evlist(
                        _ev_key(
                            1,
                            1114112,
                            0,
                            "\U0001f468\u200d",
                            0,
                            0,
                            False,
                            "\U0001f468\u200d",
                            "\U0001f468\u200d",
                        )
                    ),
                    "",
                    True,
                ),
                _sstep(
                    0,
                    "f09f91a9",
                    4,
                    _evlist(
                        _ev_key(
                            1,
                            128105,
                            0,
                            "\U0001f469",
                            0,
                            0,
                            False,
                            "\U0001f469",
                            "\U0001f469",
                        )
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "many keys one read",
            _slist(
                _sstep(
                    0,
                    "68656c6c6f1b5b411b5b420d",
                    12,
                    _evlist(
                        _ev_key(1, 104, 0, "h", 0, 0, False, "h", "h"),
                        _ev_key(1, 101, 0, "e", 0, 0, False, "e", "e"),
                        _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l"),
                        _ev_key(1, 108, 0, "l", 0, 0, False, "l", "l"),
                        _ev_key(1, 111, 0, "o", 0, 0, False, "o", "o"),
                        _ev_key(1, 1114113, 0, "", 0, 0, False, "up", "up"),
                        _ev_key(1, 1114114, 0, "", 0, 0, False, "down", "down"),
                        _ev_key(1, 13, 0, "", 0, 0, False, "enter", "enter"),
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "lookup table whole buffer",
            _slist(
                _sstep(
                    0,
                    "1b5b313b3541",
                    6,
                    _evlist(
                        _ev_key(1, 1114113, 4, "", 0, 0, False, "ctrl+up", "ctrl+up")
                    ),
                    "",
                    True,
                ),
                _sstep(1, "", 0, _evlist(), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "lookup table after expiry",
            _slist(
                _sstep(0, "1b5b313b35", 0, _evlist(), "1b5b313b35", True),
                _sstep(1, "", 5, _evlist(_ev_unk(0, "1b5b313b35")), "", True),
            ),
        )
    )
    cases.append(
        W13SplitCase(
            "win32 surrogate pair split",
            _slist(
                _sstep(
                    0, "1b5b303b303b35353335373b313b303b315f", 18, _evlist(), "", False
                ),
                _sstep(
                    0,
                    "1b5b303b303b35363833323b313b303b315f",
                    18,
                    _evlist(
                        _ev_key(
                            1,
                            128512,
                            0,
                            "\U0001f600",
                            0,
                            0,
                            False,
                            "\U0001f600",
                            "\U0001f600",
                        )
                    ),
                    "",
                    False,
                ),
                _sstep(1, "", 0, _evlist(), "", False),
            ),
        )
    )
    return cases^


def _slist(*steps: W13SplitStep) -> List[W13SplitStep]:
    var out = List[W13SplitStep]()
    for s in steps:
        out.append(s.copy())
    return out^
