"""GENERATED FILE — do not edit by hand.

Golden decode cases for tests/test_w15_decoder.mojo (task W1.5,
00 §4.7-§4.8). Source of truth (D16):
tests/goldens/ultraviolet/decode/mouse_sgr.json (TERM-070/071/072),
decode/mouse_x10.json (TERM-073/071), the paste-marker rows of
decode/csi_tilde_keys.json (TERM-081) and the focus/blur/colour-scheme
rows of decode/replies.json (TERM-083/084).
Regenerate with: python3 tools/goldens/gen_w15_data.py

Input bytes travel as hex (Mojo string literals cannot hold the
non-UTF-8 X10 coordinate bytes); `hex_bytes` decodes them.
"""

from std.collections import List


struct W15DecodeStep(Copyable, Movable):
    var n: Int
    var kind: Int
    var x: Int
    var y: Int
    var button: Int
    var mod: Int
    var mods_csv: String
    var code: Int
    var text: String
    var has_str: Bool
    var str_out: String
    var data_hex: String

    def __init__(
        out self,
        n: Int,
        kind: Int,
        x: Int,
        y: Int,
        button: Int,
        mod: Int,
        mods_csv: String,
        code: Int,
        text: String,
        has_str: Bool,
        str_out: String,
        data_hex: String,
    ):
        self.n = n
        self.kind = kind
        self.x = x
        self.y = y
        self.button = button
        self.mod = mod
        self.mods_csv = mods_csv
        self.code = code
        self.text = text
        self.has_str = has_str
        self.str_out = str_out
        self.data_hex = data_hex


struct W15DecodeCase(Copyable, Movable):
    var name: String
    var input_hex: String
    var steps: List[W15DecodeStep]

    def __init__(
        out self, name: String, input_hex: String, var steps: List[W15DecodeStep]
    ):
        self.name = name
        self.input_hex = input_hex
        self.steps = steps^


def w15_sgr_cases() -> List[W15DecodeCase]:
    var out = List[W15DecodeCase](capacity=62)
    out.append(
        W15DecodeCase(
            'case 1: "\\x1b[<0;10;5M"',
            "1b5b3c303b31303b354d",
            [W15DecodeStep(10, 3, 9, 4, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 2: "\\x1b[<0;10;5m"',
            "1b5b3c303b31303b356d",
            [W15DecodeStep(10, 4, 9, 4, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 3: "\\x1b[<1;10;5M"',
            "1b5b3c313b31303b354d",
            [W15DecodeStep(10, 3, 9, 4, 2, 0, "", 0, "", True, "middle", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 4: "\\x1b[<1;10;5m"',
            "1b5b3c313b31303b356d",
            [W15DecodeStep(10, 4, 9, 4, 2, 0, "", 0, "", True, "middle", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 5: "\\x1b[<2;10;5M"',
            "1b5b3c323b31303b354d",
            [W15DecodeStep(10, 3, 9, 4, 3, 0, "", 0, "", True, "right", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 6: "\\x1b[<2;10;5m"',
            "1b5b3c323b31303b356d",
            [W15DecodeStep(10, 4, 9, 4, 3, 0, "", 0, "", True, "right", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 7: "\\x1b[<3;10;5M"',
            "1b5b3c333b31303b354d",
            [W15DecodeStep(10, 3, 9, 4, 0, 0, "", 0, "", True, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 8: "\\x1b[<3;10;5m"',
            "1b5b3c333b31303b356d",
            [W15DecodeStep(10, 4, 9, 4, 0, 0, "", 0, "", True, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 9: "\\x1b[<4;10;5M"',
            "1b5b3c343b31303b354d",
            [W15DecodeStep(10, 3, 9, 4, 1, 1, "shift", 0, "", True, "shift+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 10: "\\x1b[<4;10;5m"',
            "1b5b3c343b31303b356d",
            [W15DecodeStep(10, 4, 9, 4, 1, 1, "shift", 0, "", True, "shift+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 11: "\\x1b[<8;10;5M"',
            "1b5b3c383b31303b354d",
            [W15DecodeStep(10, 3, 9, 4, 1, 2, "alt", 0, "", True, "alt+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 12: "\\x1b[<8;10;5m"',
            "1b5b3c383b31303b356d",
            [W15DecodeStep(10, 4, 9, 4, 1, 2, "alt", 0, "", True, "alt+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 13: "\\x1b[<16;10;5M"',
            "1b5b3c31363b31303b354d",
            [W15DecodeStep(11, 3, 9, 4, 1, 4, "ctrl", 0, "", True, "ctrl+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 14: "\\x1b[<16;10;5m"',
            "1b5b3c31363b31303b356d",
            [W15DecodeStep(11, 4, 9, 4, 1, 4, "ctrl", 0, "", True, "ctrl+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 15: "\\x1b[<20;10;5M"',
            "1b5b3c32303b31303b354d",
            [
                W15DecodeStep(
                    11, 3, 9, 4, 1, 5, "shift,ctrl", 0, "", True, "ctrl+shift+left", ""
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 16: "\\x1b[<20;10;5m"',
            "1b5b3c32303b31303b356d",
            [
                W15DecodeStep(
                    11, 4, 9, 4, 1, 5, "shift,ctrl", 0, "", True, "ctrl+shift+left", ""
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 17: "\\x1b[<28;10;5M"',
            "1b5b3c32383b31303b354d",
            [
                W15DecodeStep(
                    11,
                    3,
                    9,
                    4,
                    1,
                    7,
                    "shift,alt,ctrl",
                    0,
                    "",
                    True,
                    "ctrl+alt+shift+left",
                    "",
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 18: "\\x1b[<28;10;5m"',
            "1b5b3c32383b31303b356d",
            [
                W15DecodeStep(
                    11,
                    4,
                    9,
                    4,
                    1,
                    7,
                    "shift,alt,ctrl",
                    0,
                    "",
                    True,
                    "ctrl+alt+shift+left",
                    "",
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 19: "\\x1b[<32;10;5M"',
            "1b5b3c33323b31303b354d",
            [W15DecodeStep(11, 6, 9, 4, 1, 0, "", 0, "", True, "left+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 20: "\\x1b[<32;10;5m"',
            "1b5b3c33323b31303b356d",
            [W15DecodeStep(11, 6, 9, 4, 1, 0, "", 0, "", True, "left+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 21: "\\x1b[<33;10;5M"',
            "1b5b3c33333b31303b354d",
            [W15DecodeStep(11, 6, 9, 4, 2, 0, "", 0, "", True, "middle+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 22: "\\x1b[<33;10;5m"',
            "1b5b3c33333b31303b356d",
            [W15DecodeStep(11, 6, 9, 4, 2, 0, "", 0, "", True, "middle+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 23: "\\x1b[<34;10;5M"',
            "1b5b3c33343b31303b354d",
            [W15DecodeStep(11, 6, 9, 4, 3, 0, "", 0, "", True, "right+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 24: "\\x1b[<34;10;5m"',
            "1b5b3c33343b31303b356d",
            [W15DecodeStep(11, 6, 9, 4, 3, 0, "", 0, "", True, "right+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 25: "\\x1b[<35;10;5M"',
            "1b5b3c33353b31303b354d",
            [W15DecodeStep(11, 6, 9, 4, 0, 0, "", 0, "", True, "motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 26: "\\x1b[<35;10;5m"',
            "1b5b3c33353b31303b356d",
            [W15DecodeStep(11, 6, 9, 4, 0, 0, "", 0, "", True, "motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 27: "\\x1b[<51;10;5M"',
            "1b5b3c35313b31303b354d",
            [W15DecodeStep(11, 6, 9, 4, 0, 4, "ctrl", 0, "", True, "ctrl+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 28: "\\x1b[<51;10;5m"',
            "1b5b3c35313b31303b356d",
            [W15DecodeStep(11, 6, 9, 4, 0, 4, "ctrl", 0, "", True, "ctrl+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 29: "\\x1b[<64;10;5M"',
            "1b5b3c36343b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 4, 0, "", 0, "", True, "wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 30: "\\x1b[<64;10;5m"',
            "1b5b3c36343b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 4, 0, "", 0, "", True, "wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 31: "\\x1b[<65;10;5M"',
            "1b5b3c36353b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 5, 0, "", 0, "", True, "wheeldown", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 32: "\\x1b[<65;10;5m"',
            "1b5b3c36353b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 5, 0, "", 0, "", True, "wheeldown", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 33: "\\x1b[<66;10;5M"',
            "1b5b3c36363b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 6, 0, "", 0, "", True, "wheelleft", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 34: "\\x1b[<66;10;5m"',
            "1b5b3c36363b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 6, 0, "", 0, "", True, "wheelleft", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 35: "\\x1b[<67;10;5M"',
            "1b5b3c36373b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 7, 0, "", 0, "", True, "wheelright", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 36: "\\x1b[<67;10;5m"',
            "1b5b3c36373b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 7, 0, "", 0, "", True, "wheelright", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 37: "\\x1b[<68;10;5M"',
            "1b5b3c36383b31303b354d",
            [
                W15DecodeStep(
                    11, 5, 9, 4, 4, 1, "shift", 0, "", True, "shift+wheelup", ""
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 38: "\\x1b[<68;10;5m"',
            "1b5b3c36383b31303b356d",
            [
                W15DecodeStep(
                    11, 5, 9, 4, 4, 1, "shift", 0, "", True, "shift+wheelup", ""
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 39: "\\x1b[<72;10;5M"',
            "1b5b3c37323b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 4, 2, "alt", 0, "", True, "alt+wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 40: "\\x1b[<72;10;5m"',
            "1b5b3c37323b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 4, 2, "alt", 0, "", True, "alt+wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 41: "\\x1b[<80;10;5M"',
            "1b5b3c38303b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 4, 4, "ctrl", 0, "", True, "ctrl+wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 42: "\\x1b[<80;10;5m"',
            "1b5b3c38303b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 4, 4, "ctrl", 0, "", True, "ctrl+wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 43: "\\x1b[<96;10;5M"',
            "1b5b3c39363b31303b354d",
            [W15DecodeStep(11, 5, 9, 4, 4, 0, "", 0, "", True, "wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 44: "\\x1b[<96;10;5m"',
            "1b5b3c39363b31303b356d",
            [W15DecodeStep(11, 5, 9, 4, 4, 0, "", 0, "", True, "wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 45: "\\x1b[<128;10;5M"',
            "1b5b3c3132383b31303b354d",
            [W15DecodeStep(12, 3, 9, 4, 8, 0, "", 0, "", True, "backward", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 46: "\\x1b[<128;10;5m"',
            "1b5b3c3132383b31303b356d",
            [W15DecodeStep(12, 4, 9, 4, 8, 0, "", 0, "", True, "backward", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 47: "\\x1b[<129;10;5M"',
            "1b5b3c3132393b31303b354d",
            [W15DecodeStep(12, 3, 9, 4, 9, 0, "", 0, "", True, "forward", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 48: "\\x1b[<129;10;5m"',
            "1b5b3c3132393b31303b356d",
            [W15DecodeStep(12, 4, 9, 4, 9, 0, "", 0, "", True, "forward", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 49: "\\x1b[<130;10;5M"',
            "1b5b3c3133303b31303b354d",
            [W15DecodeStep(12, 3, 9, 4, 10, 0, "", 0, "", True, "button10", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 50: "\\x1b[<130;10;5m"',
            "1b5b3c3133303b31303b356d",
            [W15DecodeStep(12, 4, 9, 4, 10, 0, "", 0, "", True, "button10", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 51: "\\x1b[<131;10;5M"',
            "1b5b3c3133313b31303b354d",
            [W15DecodeStep(12, 3, 9, 4, 11, 0, "", 0, "", True, "button11", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 52: "\\x1b[<131;10;5m"',
            "1b5b3c3133313b31303b356d",
            [W15DecodeStep(12, 4, 9, 4, 11, 0, "", 0, "", True, "button11", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 53: "\\x1b[<160;10;5M"',
            "1b5b3c3136303b31303b354d",
            [W15DecodeStep(12, 6, 9, 4, 8, 0, "", 0, "", True, "backward+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 54: "\\x1b[<160;10;5m"',
            "1b5b3c3136303b31303b356d",
            [W15DecodeStep(12, 6, 9, 4, 8, 0, "", 0, "", True, "backward+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 55: "\\x1b[<0;1;1M"',
            "1b5b3c303b313b314d",
            [W15DecodeStep(9, 3, 0, 0, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 56: "\\x1b[<0;0;0M"',
            "1b5b3c303b303b304d",
            [W15DecodeStep(9, 3, -1, -1, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 57: "\\x1b[<0;300;200M"',
            "1b5b3c303b3330303b3230304d",
            [W15DecodeStep(13, 3, 299, 199, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 58: "\\x1b[<0;10M"',
            "1b5b3c303b31304d",
            [
                W15DecodeStep(
                    8, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b3c303b31304d"
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 59: "\\x1b[<0;10;5;7M"',
            "1b5b3c303b31303b353b374d",
            [
                W15DecodeStep(
                    12, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b3c303b31303b353b374d"
                )
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 60: "\\x1b[<M"',
            "1b5b3c4d",
            [W15DecodeStep(4, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b3c4d")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 61: "\\x1b[<35;1;1m"',
            "1b5b3c33353b313b316d",
            [W15DecodeStep(10, 6, 0, 0, 0, 0, "", 0, "", True, "motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 62: "\\x1b[<0;1000;2000M"',
            "1b5b3c303b313030303b323030304d",
            [W15DecodeStep(15, 3, 999, 1999, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    return out^


def w15_x10_cases() -> List[W15DecodeCase]:
    var out = List[W15DecodeCase](capacity=21)
    out.append(
        W15DecodeCase(
            'case 1: "\\x1b[M *%"',
            "1b5b4d202a25",
            [W15DecodeStep(6, 3, 9, 4, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 2: "\\x1b[M!*%"',
            "1b5b4d212a25",
            [W15DecodeStep(6, 3, 9, 4, 2, 0, "", 0, "", True, "middle", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 3: "\\x1b[M\\"*%"',
            "1b5b4d222a25",
            [W15DecodeStep(6, 3, 9, 4, 3, 0, "", 0, "", True, "right", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 4: "\\x1b[M#*%"',
            "1b5b4d232a25",
            [W15DecodeStep(6, 4, 9, 4, 0, 0, "", 0, "", True, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 5: "\\x1b[M$*%"',
            "1b5b4d242a25",
            [W15DecodeStep(6, 3, 9, 4, 1, 1, "shift", 0, "", True, "shift+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 6: "\\x1b[M(*%"',
            "1b5b4d282a25",
            [W15DecodeStep(6, 3, 9, 4, 1, 2, "alt", 0, "", True, "alt+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 7: "\\x1b[M0*%"',
            "1b5b4d302a25",
            [W15DecodeStep(6, 3, 9, 4, 1, 4, "ctrl", 0, "", True, "ctrl+left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 8: "\\x1b[M@*%"',
            "1b5b4d402a25",
            [W15DecodeStep(6, 6, 9, 4, 1, 0, "", 0, "", True, "left+motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 9: "\\x1b[MC*%"',
            "1b5b4d432a25",
            [W15DecodeStep(6, 6, 9, 4, 0, 0, "", 0, "", True, "motion", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 10: "\\x1b[M`*%"',
            "1b5b4d602a25",
            [W15DecodeStep(6, 5, 9, 4, 4, 0, "", 0, "", True, "wheelup", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 11: "\\x1b[Ma*%"',
            "1b5b4d612a25",
            [W15DecodeStep(6, 5, 9, 4, 5, 0, "", 0, "", True, "wheeldown", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 12: "\\x1b[Mb*%"',
            "1b5b4d622a25",
            [W15DecodeStep(6, 5, 9, 4, 6, 0, "", 0, "", True, "wheelleft", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 13: "\\x1b[Mc*%"',
            "1b5b4d632a25",
            [W15DecodeStep(6, 5, 9, 4, 7, 0, "", 0, "", True, "wheelright", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 14: "\\x1b[M\\xa0*%"',
            "1b5b4da02a25",
            [W15DecodeStep(6, 3, 9, 4, 8, 0, "", 0, "", True, "backward", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 15: "\\x1b[M\\xa1*%"',
            "1b5b4da12a25",
            [W15DecodeStep(6, 3, 9, 4, 9, 0, "", 0, "", True, "forward", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 16: "\\x1b[M !!"',
            "1b5b4d202121",
            [W15DecodeStep(6, 3, 0, 0, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 17: "\\x1b[M \\xff\\xff"',
            "1b5b4d20ffff",
            [W15DecodeStep(6, 3, 222, 222, 1, 0, "", 0, "", True, "left", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 18: "\\x1b[M"',
            "1b5b4d",
            [W15DecodeStep(3, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b4d")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 19: "\\x1b[M "',
            "1b5b4d20",
            [
                W15DecodeStep(3, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b4d"),
                W15DecodeStep(1, 1, 0, 0, 0, 0, "", 32, " ", True, "space", ""),
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 20: "\\x1b[M !"',
            "1b5b4d2021",
            [
                W15DecodeStep(3, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b4d"),
                W15DecodeStep(1, 1, 0, 0, 0, 0, "", 32, " ", True, "space", ""),
                W15DecodeStep(1, 1, 0, 0, 0, 0, "", 33, "!", True, "!", ""),
            ],
        )
    )
    out.append(
        W15DecodeCase(
            'case 21: "\\x1b[M`A1"',
            "1b5b4d604131",
            [W15DecodeStep(6, 5, 32, 16, 4, 0, "", 0, "", True, "wheelup", "")],
        )
    )
    return out^


def w15_paste_marker_cases() -> List[W15DecodeCase]:
    var out = List[W15DecodeCase](capacity=2)
    out.append(
        W15DecodeCase(
            'case 1: "\\x1b[200~"',
            "1b5b3230307e",
            [W15DecodeStep(6, 7, 0, 0, 0, 0, "", 0, "", False, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 2: "\\x1b[201~"',
            "1b5b3230317e",
            [W15DecodeStep(6, 8, 0, 0, 0, 0, "", 0, "", False, "", "")],
        )
    )
    return out^


def w15_focus_scheme_cases() -> List[W15DecodeCase]:
    var out = List[W15DecodeCase](capacity=5)
    out.append(
        W15DecodeCase(
            'case 1: "\\x1b[I"',
            "1b5b49",
            [W15DecodeStep(3, 10, 0, 0, 0, 0, "", 0, "", False, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 2: "\\x1b[O"',
            "1b5b4f",
            [W15DecodeStep(3, 11, 0, 0, 0, 0, "", 0, "", False, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 3: "\\x1b[?997;1n"',
            "1b5b3f3939373b316e",
            [W15DecodeStep(9, 12, 0, 0, 0, 0, "", 0, "", False, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 4: "\\x1b[?997;2n"',
            "1b5b3f3939373b326e",
            [W15DecodeStep(9, 13, 0, 0, 0, 0, "", 0, "", False, "", "")],
        )
    )
    out.append(
        W15DecodeCase(
            'case 5: "\\x1b[?997;3n"',
            "1b5b3f3939373b336e",
            [
                W15DecodeStep(
                    9, 16, 0, 0, 0, 0, "", 0, "", False, "", "1b5b3f3939373b336e"
                )
            ],
        )
    )
    return out^


def _hex_val(c: Int) -> Int:
    """Hex digit value (the goldens are lowercase; accept both)."""
    if c >= 48 and c <= 57:
        return c - 48
    if c >= 97 and c <= 102:
        return c - 97 + 10
    if c >= 65 and c <= 70:
        return c - 65 + 10
    return 0


def hex_bytes(hex_str: String) -> List[UInt8]:
    """Decode a hex string (the goldens' canonical byte form) into
    a byte list. Mojo string literals cannot hold invalid UTF-8, so
    every golden input travels as hex."""
    var digits = List[Int](capacity=hex_str.byte_length())
    for b in hex_str.bytes():
        digits.append(_hex_val(Int(b)))
    var out = List[UInt8](capacity=len(digits) // 2)
    var i = 0
    while i + 1 < len(digits):
        out.append(UInt8(digits[i] * 16 + digits[i + 1]))
        i += 2
    return out^
