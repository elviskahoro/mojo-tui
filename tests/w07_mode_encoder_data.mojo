"""GENERATED FILE — do not edit by hand.

Golden cases for tests/test_w07_mode_encoders.mojo (task W1.7, D16).
Source of truth: tests/goldens/ultraviolet/encode/mode_encoders.json
(TERM-101..TERM-105 cases only; the bracketed-paste, mouse and kitty
keyboard cases in the same golden belong to W1.4-W1.6). Inputs mirror
the Go generator tests/goldens/gen/cmd/ultraviolet/screen.go.
Regenerate with: python3 tools/encoders/gen_w07_data.py
"""

from std.collections import List


struct CursorCase:
    var name: String
    var shape: Int
    var blink: Bool
    var param: Int
    var out: String

    def __init__(
        out self, name: String, shape: Int, blink: Bool, param: Int, expected: String
    ):
        self.name = name
        self.shape = shape
        self.blink = blink
        self.param = param
        self.out = expected


struct ColorCase:
    var name: String
    var kind: Int  # 0 RGB(a,b,c), 1 Ansi16(a), 2 Ansi256(a), 3 NoColor
    var a: Int
    var b: Int
    var c: Int
    var bg_out: String
    var fg_out: String
    var cur_out: String

    def __init__(
        out self,
        name: String,
        kind: Int,
        a: Int,
        b: Int,
        c: Int,
        bg: String,
        fg: String,
        cur: String,
    ):
        self.name = name
        self.kind = kind
        self.a = a
        self.b = b
        self.c = c
        self.bg_out = bg
        self.fg_out = fg
        self.cur_out = cur


struct TitleCase:
    var title: String
    var out: String

    def __init__(out self, title: String, expected: String):
        self.title = title
        self.out = expected


struct ProgressCase:
    var state: Int  # -1 = nil bar (no-arg reset overload)
    var value: Int
    var clamped: Int
    var out: String

    def __init__(out self, state: Int, value: Int, clamped: Int, expected: String):
        self.state = state
        self.value = value
        self.clamped = clamped
        self.out = expected


struct StatusCase:
    var name: String
    var state: String
    var id: String
    var app: String
    var kind: String
    var progress: Int
    var has_progress: Bool
    var title: String
    var message: String
    var out: String
    var error: String  # non-empty: encode must raise with this message

    def __init__(
        out self,
        name: String,
        state: String,
        id: String,
        app: String,
        kind: String,
        progress: Int,
        has_progress: Bool,
        title: String,
        message: String,
        expected: String,
        error: String,
    ):
        self.name = name
        self.state = state
        self.id = id
        self.app = app
        self.kind = kind
        self.progress = progress
        self.has_progress = has_progress
        self.title = title
        self.message = message
        self.out = expected
        self.error = error


def cursor_cases() -> List[CursorCase]:
    # 6 entries
    var cases = List[CursorCase](capacity=6)
    cases.append(
        CursorCase("CursorShape.Encode block blink=true", 0, True, 1, "\x1b[1 q")
    )
    cases.append(
        CursorCase("CursorShape.Encode block blink=false", 0, False, 2, "\x1b[2 q")
    )
    cases.append(
        CursorCase("CursorShape.Encode underline blink=true", 1, True, 3, "\x1b[3 q")
    )
    cases.append(
        CursorCase("CursorShape.Encode underline blink=false", 1, False, 4, "\x1b[4 q")
    )
    cases.append(
        CursorCase("CursorShape.Encode bar blink=true", 2, True, 5, "\x1b[5 q")
    )
    cases.append(
        CursorCase("CursorShape.Encode bar blink=false", 2, False, 6, "\x1b[6 q")
    )
    return cases^


def color_cases() -> List[ColorCase]:
    # 5 entries
    var cases = List[ColorCase](capacity=5)
    cases.append(
        ColorCase(
            "rgb",
            0,
            34,
            34,
            34,
            "\x1b]11;#222222\x07",
            "\x1b]10;#222222\x07",
            "\x1b]12;#222222\x07",
        )
    )
    cases.append(
        ColorCase(
            "ansi red",
            1,
            1,
            0,
            0,
            "\x1b]11;#800000\x07",
            "\x1b]10;#800000\x07",
            "\x1b]12;#800000\x07",
        )
    )
    cases.append(
        ColorCase(
            "indexed 208",
            2,
            208,
            0,
            0,
            "\x1b]11;#ff8700\x07",
            "\x1b]10;#ff8700\x07",
            "\x1b]12;#ff8700\x07",
        )
    )
    cases.append(
        ColorCase(
            "nil (reset)", 3, 0, 0, 0, "\x1b]111\x07", "\x1b]110\x07", "\x1b]112\x07"
        )
    )
    cases.append(
        ColorCase(
            "rgba translucent",
            0,
            32,
            64,
            96,
            "\x1b]11;#204060\x07",
            "\x1b]10;#204060\x07",
            "\x1b]12;#204060\x07",
        )
    )
    return cases^


def title_cases() -> List[TitleCase]:
    # 4 entries
    var cases = List[TitleCase](capacity=4)
    cases.append(TitleCase("hello", "\x1b]2;hello\x07"))
    cases.append(TitleCase("", "\x1b]2;\x07"))
    cases.append(TitleCase("with\x07bel", "\x1b]2;with\x07bel\x07"))
    cases.append(
        TitleCase("\xe6\x97\xa5\xe6\x9c\xac", "\x1b]2;\xe6\x97\xa5\xe6\x9c\xac\x07")
    )
    return cases^


def progress_cases() -> List[ProgressCase]:
    # 26 entries
    var cases = List[ProgressCase](capacity=26)
    cases.append(ProgressCase(0, -5, 0, "\x1b]9;4;0\x07"))
    cases.append(ProgressCase(0, 0, 0, "\x1b]9;4;0\x07"))
    cases.append(ProgressCase(0, 42, 42, "\x1b]9;4;0\x07"))
    cases.append(ProgressCase(0, 100, 100, "\x1b]9;4;0\x07"))
    cases.append(ProgressCase(0, 150, 100, "\x1b]9;4;0\x07"))
    cases.append(ProgressCase(1, -5, 0, "\x1b]9;4;1;0\x07"))
    cases.append(ProgressCase(1, 0, 0, "\x1b]9;4;1;0\x07"))
    cases.append(ProgressCase(1, 42, 42, "\x1b]9;4;1;42\x07"))
    cases.append(ProgressCase(1, 100, 100, "\x1b]9;4;1;100\x07"))
    cases.append(ProgressCase(1, 150, 100, "\x1b]9;4;1;100\x07"))
    cases.append(ProgressCase(2, -5, 0, "\x1b]9;4;2;0\x07"))
    cases.append(ProgressCase(2, 0, 0, "\x1b]9;4;2;0\x07"))
    cases.append(ProgressCase(2, 42, 42, "\x1b]9;4;2;42\x07"))
    cases.append(ProgressCase(2, 100, 100, "\x1b]9;4;2;100\x07"))
    cases.append(ProgressCase(2, 150, 100, "\x1b]9;4;2;100\x07"))
    cases.append(ProgressCase(3, -5, 0, "\x1b]9;4;3\x07"))
    cases.append(ProgressCase(3, 0, 0, "\x1b]9;4;3\x07"))
    cases.append(ProgressCase(3, 42, 42, "\x1b]9;4;3\x07"))
    cases.append(ProgressCase(3, 100, 100, "\x1b]9;4;3\x07"))
    cases.append(ProgressCase(3, 150, 100, "\x1b]9;4;3\x07"))
    cases.append(ProgressCase(4, -5, 0, "\x1b]9;4;4;0\x07"))
    cases.append(ProgressCase(4, 0, 0, "\x1b]9;4;4;0\x07"))
    cases.append(ProgressCase(4, 42, 42, "\x1b]9;4;4;42\x07"))
    cases.append(ProgressCase(4, 100, 100, "\x1b]9;4;4;100\x07"))
    cases.append(ProgressCase(4, 150, 100, "\x1b]9;4;4;100\x07"))
    cases.append(ProgressCase(-1, 0, 0, "\x1b]9;4;0\x07"))
    return cases^


def status_cases() -> List[StatusCase]:
    # 8 entries
    var cases = List[StatusCase](capacity=8)
    cases.append(
        StatusCase(
            "nil", "", "", "", "", 0, False, "", "", "\x1b]7501;state=clear\x07", ""
        )
    )
    cases.append(
        StatusCase(
            "idle", "idle", "", "", "", 0, False, "", "", "\x1b]7501;state=idle\x07", ""
        )
    )
    cases.append(
        StatusCase(
            "working",
            "working",
            "",
            "demo",
            "",
            40,
            True,
            "Build",
            "compiling",
            "\x1b]7501;state=working:progress=40:app=demo:title=QnVpbGQ=:msg=Y29tcGlsaW5n\x07",
            "",
        )
    )
    cases.append(
        StatusCase(
            "blocked",
            "blocked",
            "job/1",
            "",
            "question",
            0,
            False,
            "",
            "",
            "\x1b]7501;state=blocked:id=job/1:kind=question\x07",
            "",
        )
    )
    cases.append(
        StatusCase(
            "done", "done", "", "", "", 0, False, "", "", "\x1b]7501;state=done\x07", ""
        )
    )
    cases.append(
        StatusCase(
            "error",
            "error",
            "",
            "",
            "",
            0,
            False,
            "",
            "boom; with=chars",
            "\x1b]7501;state=error:msg=Ym9vbTsgd2l0aD1jaGFycw==\x07",
            "",
        )
    )
    cases.append(
        StatusCase(
            "clear",
            "clear",
            "job/1",
            "",
            "",
            0,
            False,
            "",
            "",
            "\x1b]7501;state=clear:id=job/1\x07",
            "",
        )
    )
    cases.append(
        StatusCase(
            "bogus",
            "bogus",
            "",
            "",
            "",
            0,
            False,
            "",
            "",
            "",
            'invalid program status: state="bogus" id=""',
        )
    )
    return cases^
