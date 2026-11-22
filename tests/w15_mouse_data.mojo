"""GENERATED FILE — do not edit by hand.

Golden cases for tests/test_w15_mouse.mojo (task W1.5, 00 §4.7).
Source of truth (D16): keys/mouse_string.json (TERM-077),
keys/mouse_pixel_to_cell.json (TERM-076), the mouse-mode/encoding
and bracketed-paste rows of encode/mode_encoders.json
(TERM-074/075/082), and the mouse/paste rows of
events/event_methods.json (TERM-077).
Regenerate with: python3 tools/goldens/gen_w15_data.py
"""

from std.collections import List


struct W15ButtonStringCase(Copyable, Movable):
    var button: Int
    var button_string: String
    var strings: List[String]

    def __init__(
        out self, button: Int, button_string: String, var strings: List[String]
    ):
        self.button = button
        self.button_string = button_string
        self.strings = strings^


def w15_button_string_cases() -> List[W15ButtonStringCase]:
    var out = List[W15ButtonStringCase](capacity=13)
    out.append(
        W15ButtonStringCase(
            0,
            "none",
            [
                "",
                "shift+",
                "alt+",
                "ctrl+",
                "",
                "",
                "",
                "",
                "",
                "",
                "ctrl+alt+",
                "ctrl+shift+",
                "ctrl+alt+shift+",
                "ctrl+alt+shift+",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            1,
            "left",
            [
                "left",
                "shift+left",
                "alt+left",
                "ctrl+left",
                "left",
                "left",
                "left",
                "left",
                "left",
                "left",
                "ctrl+alt+left",
                "ctrl+shift+left",
                "ctrl+alt+shift+left",
                "ctrl+alt+shift+left",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            2,
            "middle",
            [
                "middle",
                "shift+middle",
                "alt+middle",
                "ctrl+middle",
                "middle",
                "middle",
                "middle",
                "middle",
                "middle",
                "middle",
                "ctrl+alt+middle",
                "ctrl+shift+middle",
                "ctrl+alt+shift+middle",
                "ctrl+alt+shift+middle",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            3,
            "right",
            [
                "right",
                "shift+right",
                "alt+right",
                "ctrl+right",
                "right",
                "right",
                "right",
                "right",
                "right",
                "right",
                "ctrl+alt+right",
                "ctrl+shift+right",
                "ctrl+alt+shift+right",
                "ctrl+alt+shift+right",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            4,
            "wheelup",
            [
                "wheelup",
                "shift+wheelup",
                "alt+wheelup",
                "ctrl+wheelup",
                "wheelup",
                "wheelup",
                "wheelup",
                "wheelup",
                "wheelup",
                "wheelup",
                "ctrl+alt+wheelup",
                "ctrl+shift+wheelup",
                "ctrl+alt+shift+wheelup",
                "ctrl+alt+shift+wheelup",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            5,
            "wheeldown",
            [
                "wheeldown",
                "shift+wheeldown",
                "alt+wheeldown",
                "ctrl+wheeldown",
                "wheeldown",
                "wheeldown",
                "wheeldown",
                "wheeldown",
                "wheeldown",
                "wheeldown",
                "ctrl+alt+wheeldown",
                "ctrl+shift+wheeldown",
                "ctrl+alt+shift+wheeldown",
                "ctrl+alt+shift+wheeldown",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            6,
            "wheelleft",
            [
                "wheelleft",
                "shift+wheelleft",
                "alt+wheelleft",
                "ctrl+wheelleft",
                "wheelleft",
                "wheelleft",
                "wheelleft",
                "wheelleft",
                "wheelleft",
                "wheelleft",
                "ctrl+alt+wheelleft",
                "ctrl+shift+wheelleft",
                "ctrl+alt+shift+wheelleft",
                "ctrl+alt+shift+wheelleft",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            7,
            "wheelright",
            [
                "wheelright",
                "shift+wheelright",
                "alt+wheelright",
                "ctrl+wheelright",
                "wheelright",
                "wheelright",
                "wheelright",
                "wheelright",
                "wheelright",
                "wheelright",
                "ctrl+alt+wheelright",
                "ctrl+shift+wheelright",
                "ctrl+alt+shift+wheelright",
                "ctrl+alt+shift+wheelright",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            8,
            "backward",
            [
                "backward",
                "shift+backward",
                "alt+backward",
                "ctrl+backward",
                "backward",
                "backward",
                "backward",
                "backward",
                "backward",
                "backward",
                "ctrl+alt+backward",
                "ctrl+shift+backward",
                "ctrl+alt+shift+backward",
                "ctrl+alt+shift+backward",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            9,
            "forward",
            [
                "forward",
                "shift+forward",
                "alt+forward",
                "ctrl+forward",
                "forward",
                "forward",
                "forward",
                "forward",
                "forward",
                "forward",
                "ctrl+alt+forward",
                "ctrl+shift+forward",
                "ctrl+alt+shift+forward",
                "ctrl+alt+shift+forward",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            10,
            "button10",
            [
                "button10",
                "shift+button10",
                "alt+button10",
                "ctrl+button10",
                "button10",
                "button10",
                "button10",
                "button10",
                "button10",
                "button10",
                "ctrl+alt+button10",
                "ctrl+shift+button10",
                "ctrl+alt+shift+button10",
                "ctrl+alt+shift+button10",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            11,
            "button11",
            [
                "button11",
                "shift+button11",
                "alt+button11",
                "ctrl+button11",
                "button11",
                "button11",
                "button11",
                "button11",
                "button11",
                "button11",
                "ctrl+alt+button11",
                "ctrl+shift+button11",
                "ctrl+alt+shift+button11",
                "ctrl+alt+shift+button11",
            ],
        )
    )
    out.append(
        W15ButtonStringCase(
            12,
            "",
            [
                "unknown",
                "shift+unknown",
                "alt+unknown",
                "ctrl+unknown",
                "unknown",
                "unknown",
                "unknown",
                "unknown",
                "unknown",
                "unknown",
                "ctrl+alt+unknown",
                "ctrl+shift+unknown",
                "ctrl+alt+shift+unknown",
                "ctrl+alt+shift+unknown",
            ],
        )
    )
    return out^


def w15_mods() -> List[Int]:
    """The 14 modifier sets the keystroke/mouse goldens sweep
    (shift, alt, ctrl, meta, hyper, super, the three locks,
    ctrl|alt, ctrl|shift, all six, all six + caps + num)."""
    var out = List[Int](capacity=14)
    for v in [0, 1, 2, 4, 8, 16, 32, 64, 128, 256, 6, 5, 63, 191]:
        out.append(v)
    return out^


struct W15PixelCase(Copyable, Movable):
    var in_x: Int
    var in_y: Int
    var col: Int
    var row: Int
    var xpixel: Int
    var ypixel: Int
    var out_x: Int
    var out_y: Int
    var out_button: Int
    var out_mod: Int

    def __init__(
        out self,
        in_x: Int,
        in_y: Int,
        col: Int,
        row: Int,
        xpixel: Int,
        ypixel: Int,
        out_x: Int,
        out_y: Int,
        out_button: Int,
        out_mod: Int,
    ):
        self.in_x = in_x
        self.in_y = in_y
        self.col = col
        self.row = row
        self.xpixel = xpixel
        self.ypixel = ypixel
        self.out_x = out_x
        self.out_y = out_y
        self.out_button = out_button
        self.out_mod = out_mod


def w15_pixel_cases() -> List[W15PixelCase]:
    var out = List[W15PixelCase](capacity=8)
    out.append(W15PixelCase(0, 0, 80, 24, 800, 480, 0, 0, 1, 4))
    out.append(W15PixelCase(9, 19, 80, 24, 800, 480, 0, 0, 1, 4))
    out.append(W15PixelCase(10, 20, 80, 24, 800, 480, 1, 1, 1, 4))
    out.append(W15PixelCase(799, 479, 80, 24, 800, 480, 79, 23, 1, 4))
    out.append(W15PixelCase(100, 100, 80, 24, 0, 0, 0, 0, 1, 4))
    out.append(W15PixelCase(100, 100, 80, 24, 800, 0, 10, 0, 1, 4))
    out.append(W15PixelCase(100, 100, 80, 24, 0, 480, 0, 5, 1, 4))
    out.append(W15PixelCase(1000, 1000, 200, 50, 1601, 999, 124, 50, 1, 4))
    return out^


struct W15EncodeCase(Copyable, Movable):
    var name: String
    var out_str: String

    def __init__(out self, name: String, out_str: String):
        self.name = name
        self.out_str = out_str


def w15_paste_encode_cases() -> List[W15EncodeCase]:
    var out = List[W15EncodeCase](capacity=2)
    out.append(W15EncodeCase("EncodeBracketedPaste true", "\x1b[?2004h"))
    out.append(W15EncodeCase("EncodeBracketedPaste false", "\x1b[?2004l"))
    return out^


def w15_mouse_mode_cases() -> List[W15EncodeCase]:
    var out = List[W15EncodeCase](capacity=5)
    out.append(
        W15EncodeCase(
            "EncodeMouseMode none", "\x1b[?9l\x1b[?1000l\x1b[?1002l\x1b[?1003l"
        )
    )
    out.append(W15EncodeCase("EncodeMouseMode press", "\x1b[?9h"))
    out.append(W15EncodeCase("EncodeMouseMode click", "\x1b[?1000h"))
    out.append(W15EncodeCase("EncodeMouseMode drag", "\x1b[?1002h"))
    out.append(W15EncodeCase("EncodeMouseMode motion", "\x1b[?1003h"))
    return out^


def w15_mouse_encoding_cases() -> List[W15EncodeCase]:
    var out = List[W15EncodeCase](capacity=3)
    out.append(
        W15EncodeCase("EncodeMouseEncoding legacy", "\x1b[?1006l\x1b[?1015l\x1b[?1016l")
    )
    out.append(W15EncodeCase("EncodeMouseEncoding sgr", "\x1b[?1006h"))
    out.append(W15EncodeCase("EncodeMouseEncoding sgr-pixel", "\x1b[?1016h"))
    return out^


struct W15EventStringCase(Copyable, Movable):
    var name: String
    var kind: Int
    var x: Int
    var y: Int
    var button: Int
    var mod: Int
    var text: String
    var str_out: String

    def __init__(
        out self,
        name: String,
        kind: Int,
        x: Int,
        y: Int,
        button: Int,
        mod: Int,
        text: String,
        str_out: String,
    ):
        self.name = name
        self.kind = kind
        self.x = x
        self.y = y
        self.button = button
        self.mod = mod
        self.text = text
        self.str_out = str_out


def w15_event_string_cases() -> List[W15EventStringCase]:
    var out = List[W15EventStringCase](capacity=6)
    out.append(W15EventStringCase("mouse click", 3, 1, 2, 1, 5, "", "ctrl+shift+left"))
    out.append(W15EventStringCase("mouse release", 4, 0, 0, 3, 0, "", "right"))
    out.append(W15EventStringCase("mouse wheel", 5, 0, 0, 5, 2, "", "alt+wheeldown"))
    out.append(
        W15EventStringCase("mouse motion no button", 6, 3, 4, 0, 0, "", "motion")
    )
    out.append(
        W15EventStringCase("mouse motion with button", 6, 0, 0, 1, 0, "", "left+motion")
    )
    out.append(
        W15EventStringCase("paste", 9, 0, 0, 0, 0, "hello\x0aworld", "hello\x0aworld")
    )
    return out^
