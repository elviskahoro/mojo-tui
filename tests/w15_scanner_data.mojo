"""GENERATED FILE — do not edit by hand.

Golden scanner cases for tests/test_w15_scanner.mojo (task W1.5,
00 §4.8). Source of truth (D16):
tests/goldens/ultraviolet/scan/bracketed_paste.json
(TERM-078/079/080/081) — every case, byte-exact.
Regenerate with: python3 tools/goldens/gen_w15_data.py

Feed/flush bytes travel as hex (some inputs are not valid UTF-8);
decoded by `hex_bytes` from tests/w15_decoder_data.mojo. Ops:
0 feed (scan with expired=false), 1 timeout, 2 eof (both scan with
expired=true).
"""

from std.collections import List


struct W15ScanEvent(Copyable, Movable):
    var kind: Int
    var x: Int
    var y: Int
    var button: Int
    var mod: Int
    var code: Int
    var text: String
    var str_out: String

    def __init__(
        out self,
        kind: Int,
        x: Int,
        y: Int,
        button: Int,
        mod: Int,
        code: Int,
        text: String,
        str_out: String,
    ):
        self.kind = kind
        self.x = x
        self.y = y
        self.button = button
        self.mod = mod
        self.code = code
        self.text = text
        self.str_out = str_out


struct W15ScanStep(Copyable, Movable):
    var op: Int
    var bytes_hex: String
    var n: Int
    var events: List[W15ScanEvent]
    var buffered_hex: String

    def __init__(
        out self,
        op: Int,
        bytes_hex: String,
        n: Int,
        var events: List[W15ScanEvent],
        buffered_hex: String,
    ):
        self.op = op
        self.bytes_hex = bytes_hex
        self.n = n
        self.events = events^
        self.buffered_hex = buffered_hex


struct W15ScanCase(Copyable, Movable):
    var name: String
    var steps: List[W15ScanStep]

    def __init__(out self, name: String, var steps: List[W15ScanStep]):
        self.name = name
        self.steps = steps^


def w15_scan_cases() -> List[W15ScanCase]:
    var out = List[W15ScanCase](capacity=18)
    out.append(
        W15ScanCase(
            "basic",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e68656c6c6f1b5b3230317e",
                    17,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "hello", "hello"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "empty",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e1b5b3230317e",
                    12,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "controls and newlines",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e610d0a6209637f6400651b5b3230317e",
                    22,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(
                            9,
                            0,
                            0,
                            0,
                            0,
                            0,
                            "a\x0d\x0ab\x09c\x7fd\x00e",
                            "a\x0d\x0ab\x09c\x7fd\x00e",
                        ),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "escape sequences inside keep raw bytes",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e611b5b41621b4f50631b5b313b3543641b5b3230317e",
                    28,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(
                            9,
                            0,
                            0,
                            0,
                            0,
                            0,
                            "a\x1b[Ab\x1bOPc\x1b[1;5Cd",
                            "a\x1b[Ab\x1bOPc\x1b[1;5Cd",
                        ),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "mouse and focus inside are discarded",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e611b5b3c303b313b314d621b5b49631b5d31313b7267623a302f302f3007641b5b3230317e",
                    43,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "abcd", "abcd"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "unicode and emoji",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e68c3a96c6c6f20e4b896e7958c20f09f91a8e2808df09f91a9e2808df09f91a720f09f87aff09f87b51b5b3230317e",
                    53,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(
                            9, 0, 0, 0, 0, 0, "héllo 世界 👨‍👩‍👧 🇯🇵", "héllo 世界 👨‍👩‍👧 🇯🇵"
                        ),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "invalid utf8 dropped",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e61ff62c3631b5b3230317e",
                    7,
                    [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")],
                    "ff62c3631b5b3230317e",
                ),
                W15ScanStep(
                    2,
                    "",
                    10,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "abc", "abc"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "text before and after",
            [
                W15ScanStep(
                    0,
                    "781b5b3230307e6d69641b5b3230317e79",
                    17,
                    [
                        W15ScanEvent(1, 0, 0, 0, 0, 120, "x", "x"),
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "mid", "mid"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(1, 0, 0, 0, 0, 121, "y", "y"),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "split across reads",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e68656c",
                    9,
                    [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")],
                    "",
                ),
                W15ScanStep(0, "6c6f1b5b32", 2, [], "1b5b32"),
                W15ScanStep(
                    0,
                    "30317e",
                    6,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "hello", "hello"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "start marker split",
            [
                W15ScanStep(0, "1b5b3230", 0, [], "1b5b3230"),
                W15ScanStep(
                    0, "307e616263", 9, [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")], ""
                ),
                W15ScanStep(
                    0,
                    "1b5b3230317e",
                    6,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "abc", "abc"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "lone ESC at chunk end waits",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e611b",
                    7,
                    [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")],
                    "1b",
                ),
                W15ScanStep(0, "621b5b3230317e", 0, [], "1b621b5b3230317e"),
                W15ScanStep(
                    2,
                    "",
                    8,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "a\x1bb", "a\x1bb"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "lone ESC inside paste then timeout",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e611b",
                    7,
                    [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")],
                    "1b",
                ),
                W15ScanStep(1, "", 1, [], ""),
                W15ScanStep(
                    0,
                    "621b5b3230317e",
                    7,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "a\x1bb", "a\x1bb"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "partial CSI inside paste then timeout",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e611b5b313b",
                    7,
                    [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")],
                    "1b5b313b",
                ),
                W15ScanStep(1, "", 4, [], ""),
                W15ScanStep(
                    0,
                    "621b5b3230317e",
                    7,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "ab", "ab"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "unterminated paste then eof",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e616263",
                    9,
                    [W15ScanEvent(7, 0, 0, 0, 0, 0, "", "")],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "nested start resets buffer",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e6162631b5b3230307e6465661b5b3230317e",
                    24,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "abcdef", "abcdef"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "end without start",
            [
                W15ScanStep(
                    0,
                    "1b5b3230317e61",
                    7,
                    [
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(1, 0, 0, 0, 0, 97, "a", "a"),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "two pastes",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e6f6e651b5b3230317e1b5b3230307e74776f1b5b3230317e",
                    30,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "one", "one"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "two", "two"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    out.append(
        W15ScanCase(
            "win32 keys inside paste",
            [
                W15ScanStep(
                    0,
                    "1b5b3230307e1b5b36353b33303b39373b313b303b315f1b5b31333b32383b31333b313b303b315f1b5b393b31353b393b313b303b315f1b5b3230317e",
                    61,
                    [
                        W15ScanEvent(7, 0, 0, 0, 0, 0, "", ""),
                        W15ScanEvent(9, 0, 0, 0, 0, 0, "a\x0a\x09", "a\x0a\x09"),
                        W15ScanEvent(8, 0, 0, 0, 0, 0, "", ""),
                    ],
                    "",
                ),
                W15ScanStep(2, "", 0, [], ""),
            ],
        )
    )
    return out^
