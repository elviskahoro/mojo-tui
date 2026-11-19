"""GENERATED FILE — do not edit by hand.

Golden cases for tests/test_w111_screen.mojo (task W1.11, D16).
Source of truth: tests/goldens/ultraviolet/screen/*.json (the scenarios
whose requirement IDs intersect 00 s4.18/s4.19) and
tests/goldens/ultraviolet/tabstop/tabstops.json (TERM-190).
Inputs mirror the Go generator tests/goldens/gen/cmd/ultraviolet/screen.go.
Regenerate with: python3 tools/goldens/gen_w111_data.py

Call opcodes (W111Call.op):
  0 DISPLAY     a=1 draws s1, a=0 is the nil drawable
  1 FLUSH
  2 ENTER_ALT   3 EXIT_ALT
  4 SHOW_CURSOR 5 HIDE_CURSOR
  6 SET_CURSOR_POS a=x b=y
  7 SET_CURSOR_STYLE a=shape(0/1/2) b=blink
  8 SET_CURSOR_COLOR a,b,c=rgb
  9 SET_BG_COLOR 10 SET_FG_COLOR (a,b,c=rgb)
 11 ENABLE_PASTE
 12 SET_MOUSE_MODE a=none/press/click/drag/motion -> 0..4
 13 SET_MOUSE_ENCODING a=legacy/sgr/sgr-pixel -> 0..2
 14 SET_KITTY a=flags
 15 SET_TITLE s1
 16 SET_PROGRESS a=state b=value
 17 SET_PROGRAM_STATUS a=1 working(progress=b), a=0 nil
 18 SET_SYNC a=1/0
 19 RESET       20 RESTORE
 21 RESIZE a=w b=h
"""

from std.collections import List


comptime W111_DISPLAY = 0
comptime W111_FLUSH = 1
comptime W111_ENTER_ALT = 2
comptime W111_EXIT_ALT = 3
comptime W111_SHOW_CURSOR = 4
comptime W111_HIDE_CURSOR = 5
comptime W111_SET_CURSOR_POS = 6
comptime W111_SET_CURSOR_STYLE = 7
comptime W111_SET_CURSOR_COLOR = 8
comptime W111_SET_BG_COLOR = 9
comptime W111_SET_FG_COLOR = 10
comptime W111_ENABLE_PASTE = 11
comptime W111_SET_MOUSE_MODE = 12
comptime W111_SET_MOUSE_ENCODING = 13
comptime W111_SET_KITTY = 14
comptime W111_SET_TITLE = 15
comptime W111_SET_PROGRESS = 16
comptime W111_SET_PROGRAM_STATUS = 17
comptime W111_SET_SYNC = 18
comptime W111_RESET = 19
comptime W111_RESTORE = 20
comptime W111_RESIZE = 21


struct W111Call(Copyable, Movable):
    var op: Int
    var a: Int
    var b: Int
    var c: Int
    var s1: String

    def __init__(
        out self, op: Int, a: Int = 0, b: Int = 0, c: Int = 0, s1: String = ""
    ):
        self.op = op
        self.a = a
        self.b = b
        self.c = c
        self.s1 = s1.copy()


struct W111Step(Copyable, Movable):
    var name: String
    var calls: List[W111Call]
    var out: String

    def __init__(out self, name: String, var calls: List[W111Call], expected: String):
        self.name = name.copy()
        self.calls = calls^
        self.out = expected.copy()


struct W111Case(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var steps: List[W111Step]

    def __init__(
        out self,
        name: String,
        width: Int,
        height: Int,
        var steps: List[W111Step],
    ):
        self.name = name.copy()
        self.width = width
        self.height = height
        self.steps = steps^


struct W111TabNav(Copyable, Movable):
    var col_lo: Int
    var col_hi: Int
    var next: List[Int]
    var prev: List[Int]
    var find_0_p3: Int
    var find_0_p99: Int
    var find_0_m1: Int
    var find_5_0: Int
    var find_last_m2: Int

    def __init__(
        out self,
        col_lo: Int,
        col_hi: Int,
        var next: List[Int],
        var prev: List[Int],
        find_0_p3: Int,
        find_0_p99: Int,
        find_0_m1: Int,
        find_5_0: Int,
        find_last_m2: Int,
    ):
        self.col_lo = col_lo
        self.col_hi = col_hi
        self.next = next^
        self.prev = prev^
        self.find_0_p3 = find_0_p3
        self.find_0_p99 = find_0_p99
        self.find_0_m1 = find_0_m1
        self.find_5_0 = find_5_0
        self.find_last_m2 = find_last_m2


struct W111TabCase(Copyable, Movable):
    var step: String
    var fresh: Bool
    var create_width: Int
    var create_interval: Int
    var set_col: Int
    var reset_col: Int
    var resize_width: Int
    var do_clear: Bool
    var width: Int
    var stops: List[Int]
    var has_nav: Bool
    var nav: W111TabNav
    var next_0: Int
    var prev_0: Int

    def __init__(
        out self,
        step: String,
        fresh: Bool,
        create_width: Int,
        create_interval: Int,
        set_col: Int,
        reset_col: Int,
        resize_width: Int,
        do_clear: Bool,
        width: Int,
        var stops: List[Int],
        has_nav: Bool,
        var nav: W111TabNav,
        next_0: Int,
        prev_0: Int,
    ):
        self.step = step.copy()
        self.fresh = fresh
        self.create_width = create_width
        self.create_interval = create_interval
        self.set_col = set_col
        self.reset_col = reset_col
        self.resize_width = resize_width
        self.do_clear = do_clear
        self.width = width
        self.stops = stops^
        self.has_nav = has_nav
        self.nav = nav^
        self.next_0 = next_0
        self.prev_0 = prev_0


def w111_cases() -> List[W111Case]:
    var cases = List[W111Case](capacity=14)

    # inline_first_frame: 20x5
    cases.append(
        W111Case(
            "inline_first_frame",
            20,
            5,
            List[W111Step](
                [
                    W111Step(
                        'Display("Hello\\nWorld")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "Hello\nWorld")]),
                        "\r\x1b[JHello\r\nWorld",
                    ),
                ]
            ),
        )
    )

    # inline_single_cell_change: 20x5
    cases.append(
        W111Case(
            "inline_single_cell_change",
            20,
            5,
            List[W111Step](
                [
                    W111Step(
                        'Display("Hello\\nWorld")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "Hello\nWorld")]),
                        "\r\x1b[JHello\r\nWorld",
                    ),
                    W111Step(
                        'Display("Hello\\nWorlD")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "Hello\nWorlD")]),
                        "\x1b[DD",
                    ),
                    W111Step(
                        "Display(nil) no change",
                        List[W111Call]([W111Call(0)]),
                        "",
                    ),
                ]
            ),
        )
    )

    # altscreen_enter_display_exit: 20x4
    cases.append(
        W111Case(
            "altscreen_enter_display_exit",
            20,
            4,
            List[W111Step](
                [
                    W111Step(
                        'Display("inline")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "inline")]),
                        "\r\x1b[Jinline",
                    ),
                    W111Step(
                        "EnterAltScreen; Flush",
                        List[W111Call]([W111Call(2), W111Call(1)]),
                        "\x1b[?1049h\x1b[?25l",
                    ),
                    W111Step(
                        'Display("full\\nscreen")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "full\nscreen")]),
                        "\x1b[H\x1b[2Jfull\r\nscreen",
                    ),
                    W111Step(
                        "ExitAltScreen; Flush",
                        List[W111Call]([W111Call(3), W111Call(1)]),
                        "\x1b[?1049l\x1b[?25l",
                    ),
                    W111Step(
                        'Display("inline again")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "inline again")]),
                        "\r\x1b[Jinline again",
                    ),
                ]
            ),
        )
    )

    # altscreen_with_visible_cursor_and_kitty: 10x3
    cases.append(
        W111Case(
            "altscreen_with_visible_cursor_and_kitty",
            10,
            3,
            List[W111Step](
                [
                    W111Step(
                        "ShowCursor; SetKeyboardEnhancements(3); Flush",
                        List[W111Call]([W111Call(4), W111Call(14, 3), W111Call(1)]),
                        "\x1b[?25l\x1b[?25h\x1b[=3;1u\x1b[?25h",
                    ),
                    W111Step(
                        "EnterAltScreen; Flush",
                        List[W111Call]([W111Call(2), W111Call(1)]),
                        "\x1b[?25l\x1b[?1049h\x1b[?25h\x1b[=3;1u\x1b[?25h",
                    ),
                    W111Step(
                        "EnterAltScreen again; Flush",
                        List[W111Call]([W111Call(2), W111Call(1)]),
                        "\x1b[?25l\x1b[?1049h\x1b[?25h\x1b[=3;1u\x1b[?25h",
                    ),
                    W111Step(
                        "ExitAltScreen; Flush",
                        List[W111Call]([W111Call(3), W111Call(1)]),
                        "\x1b[?25l\x1b[?1049l\x1b[?25h\x1b[=3;1u\x1b[?25h",
                    ),
                ]
            ),
        )
    )

    # cursor_visible_positioned: 20x3
    cases.append(
        W111Case(
            "cursor_visible_positioned",
            20,
            3,
            List[W111Step](
                [
                    W111Step(
                        'ShowCursor; SetCursorPosition(3,1); Display("ab\\ncd")',
                        List[W111Call](
                            [
                                W111Call(4),
                                W111Call(6, 3, 1),
                                W111Call(0, 1, 0, 0, "ab\ncd"),
                            ]
                        ),
                        "\x1b[?25l\x1b[?25h\r\x1b[Jab\r\ncd\x1b[?25h",
                    ),
                    W111Step(
                        'SetCursorPosition(0,0); Display("ab\\ncX")',
                        List[W111Call]([W111Call(6), W111Call(0, 1, 0, 0, "ab\ncX")]),
                        "\x1b[?25l\x1b[C\rcX\x1b[?25h",
                    ),
                    W111Step(
                        "Flush with nothing pending",
                        List[W111Call]([W111Call(1)]),
                        "",
                    ),
                ]
            ),
        )
    )

    # synchronized_updates: 20x3
    cases.append(
        W111Case(
            "synchronized_updates",
            20,
            3,
            List[W111Step](
                [
                    W111Step(
                        'SetSynchronizedUpdates(true); ShowCursor; Display("sync")',
                        List[W111Call](
                            [W111Call(18, 1), W111Call(4), W111Call(0, 1, 0, 0, "sync")]
                        ),
                        "\x1b[?2026h\x1b[?25h\r\x1b[Jsync\x1b[?2026l",
                    ),
                    W111Step(
                        "Flush with nothing pending",
                        List[W111Call]([W111Call(1)]),
                        "",
                    ),
                ]
            ),
        )
    )

    # inline_cursor_at_last_column: 5x2
    cases.append(
        W111Case(
            "inline_cursor_at_last_column",
            5,
            2,
            List[W111Step](
                [
                    W111Step(
                        'Display("abcde")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "abcde")]),
                        "\r\x1b[Jabcde",
                    ),
                ]
            ),
        )
    )

    # reset_and_restore_all_modes: 20x3
    cases.append(
        W111Case(
            "reset_and_restore_all_modes",
            20,
            3,
            List[W111Step](
                [
                    W111Step(
                        'Display("app")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "app")]),
                        "\r\x1b[Japp",
                    ),
                    W111Step(
                        "set all modes; Flush",
                        List[W111Call](
                            [
                                W111Call(2),
                                W111Call(4),
                                W111Call(7, 2),
                                W111Call(8, 148, 138, 227),
                                W111Call(9, 34, 34, 34),
                                W111Call(10, 247, 241, 255),
                                W111Call(11),
                                W111Call(12, 4),
                                W111Call(13, 1),
                                W111Call(14, 3),
                                W111Call(15, 0, 0, 0, "demo"),
                                W111Call(16, 1, 50),
                                W111Call(17, 2),
                                W111Call(1),
                            ]
                        ),
                        (
                            "\x1b[?25l\x1b[?1049h\x1b[?25l\x1b[?25h\x1b[6"
                            " q\x1b]12;#948ae3\x07\x1b]11;#222222\x07\x1b]10;#f7f1ff\x07\x1b[?2004h\x1b[?1003h\x1b[?1006h\x1b[=3;1u\x1b]2;demo\x07\x1b]9;4;1;50\x07\x1b]7501;state=working\x07\x1b[?25h"
                        ),
                    ),
                    W111Step(
                        'Display("full")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "full")]),
                        "\x1b[?25l\x1b[H\x1b[2Jfull\x1b[?25h",
                    ),
                    W111Step(
                        "Reset; Flush",
                        List[W111Call]([W111Call(19), W111Call(1)]),
                        (
                            "\x1b[?25l\x1b[=0;1u\x1b[?1049l\x1b[=0;1u\x1b[?9l\x1b[?1000l\x1b[?1002l\x1b[?1003l\x1b[?1006l\x1b[?1015l\x1b[?1016l\x1b[?25h\x1b[0"
                            " q\x1b]112\x07\x1b]111\x07\x1b]110\x07\x1b[?2004l\x1b]2;\x07\x1b]9;4;0\x07\x1b[?25h"
                        ),
                    ),
                    W111Step(
                        "Restore; Flush",
                        List[W111Call]([W111Call(20), W111Call(1)]),
                        (
                            "\x1b[?25l\x1b[?1049h\x1b[?25h\x1b[=3;1u\x1b[?1003h\x1b[?1006h\x1b[6"
                            " q\x1b]12;#948ae3\x07\x1b]11;#222222\x07\x1b]10;#f7f1ff\x07\x1b[?2004h\x1b]2;demo\x07\x1b]9;4;1;50\x07\x1b]7501;state=working\x07\x1b[3;1H\x1b[?25h"
                        ),
                    ),
                ]
            ),
        )
    )

    # reset_defaults: 20x3
    cases.append(
        W111Case(
            "reset_defaults",
            20,
            3,
            List[W111Step](
                [
                    W111Step(
                        'Display("x")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "x")]),
                        "\r\x1b[Jx",
                    ),
                    W111Step(
                        "Reset; Flush",
                        List[W111Call]([W111Call(19), W111Call(1)]),
                        "\x1b[?25h",
                    ),
                    W111Step(
                        "Restore; Flush",
                        List[W111Call]([W111Call(20), W111Call(1)]),
                        "\x1b[?25l\r\n\n",
                    ),
                ]
            ),
        )
    )

    # reset_hidden_cursor_block_steady: 20x3
    cases.append(
        W111Case(
            "reset_hidden_cursor_block_steady",
            20,
            3,
            List[W111Step](
                [
                    W111Step(
                        (
                            "ShowCursor; SetCursorStyle(block, blink=false);"
                            " HideCursor; Flush"
                        ),
                        List[W111Call](
                            [W111Call(4), W111Call(7), W111Call(5), W111Call(1)]
                        ),
                        "\x1b[?25h\x1b[2 q\x1b[?25l",
                    ),
                    W111Step(
                        "Reset; Flush",
                        List[W111Call]([W111Call(19), W111Call(1)]),
                        "\x1b[0 q",
                    ),
                ]
            ),
        )
    )

    # setters_repeated: 20x3
    cases.append(
        W111Case(
            "setters_repeated",
            20,
            3,
            List[W111Step](
                [
                    W111Step(
                        "SetMouseMode(drag) x2; Flush",
                        List[W111Call]([W111Call(12, 3), W111Call(12, 3), W111Call(1)]),
                        "\x1b[?1002h\x1b[?1002h",
                    ),
                    W111Step(
                        "EnableBracketedPaste x2; Flush",
                        List[W111Call]([W111Call(11), W111Call(11), W111Call(1)]),
                        "\x1b[?2004h\x1b[?2004h",
                    ),
                    W111Step(
                        'SetWindowTitle("t") x2; Flush',
                        List[W111Call](
                            [
                                W111Call(15, 0, 0, 0, "t"),
                                W111Call(15, 0, 0, 0, "t"),
                                W111Call(1),
                            ]
                        ),
                        "\x1b]2;t\x07\x1b]2;t\x07",
                    ),
                    W111Step(
                        "SetCursorStyle(bar,true) x2; Flush",
                        List[W111Call](
                            [W111Call(7, 2, 1), W111Call(7, 2, 1), W111Call(1)]
                        ),
                        "\x1b[?25l\x1b[5 q\x1b[5 q\x1b[?25h",
                    ),
                    W111Step(
                        "HideCursor x2; Flush",
                        List[W111Call]([W111Call(5), W111Call(5), W111Call(1)]),
                        "\x1b[?25l\x1b[?25l",
                    ),
                ]
            ),
        )
    )

    # program_status: 10x2
    cases.append(
        W111Case(
            "program_status",
            10,
            2,
            List[W111Step](
                [
                    W111Step(
                        "SetProgramStatus(working 40%); Flush",
                        List[W111Call]([W111Call(17, 1, 40), W111Call(1)]),
                        "\x1b]7501;state=working:progress=40\x07",
                    ),
                    W111Step(
                        "Reset; Flush",
                        List[W111Call]([W111Call(19), W111Call(1)]),
                        "\x1b[?25h",
                    ),
                    W111Step(
                        "Restore; Flush",
                        List[W111Call]([W111Call(20), W111Call(1)]),
                        "\x1b[?25l\x1b]7501;state=working:progress=40\x07\r\n\x1b[A\x1b[J",
                    ),
                    W111Step(
                        "SetProgramStatus(nil); Flush",
                        List[W111Call]([W111Call(17), W111Call(1)]),
                        "\x1b]7501;state=clear\x07",
                    ),
                ]
            ),
        )
    )

    # resize_inline: 10x3
    cases.append(
        W111Case(
            "resize_inline",
            10,
            3,
            List[W111Step](
                [
                    W111Step(
                        'Display("aaaa\\nbbbb\\ncccc")',
                        List[W111Call]([W111Call(0, 1, 0, 0, "aaaa\nbbbb\ncccc")]),
                        "\r\x1b[Jaaaa\r\nbbbb\r\ncccc",
                    ),
                    W111Step(
                        'Resize(8,2); Display("aaaa\\nbbbb")',
                        List[W111Call](
                            [W111Call(21, 8, 2), W111Call(0, 1, 0, 0, "aaaa\nbbbb")]
                        ),
                        "\r\x1b[2A\x1b[Jaaaa\r\nbbbb\r",
                    ),
                    W111Step(
                        'Resize(12,4); Display("aaaa\\nbbbb\\ncccc\\ndddd")',
                        List[W111Call](
                            [
                                W111Call(21, 12, 4),
                                W111Call(0, 1, 0, 0, "aaaa\nbbbb\ncccc\ndddd"),
                            ]
                        ),
                        "\x1b[A\x1b[Jaaaa\r\nbbbb\r\ncccc\r\ndddd\r",
                    ),
                ]
            ),
        )
    )

    # resize_altscreen: 10x3
    cases.append(
        W111Case(
            "resize_altscreen",
            10,
            3,
            List[W111Step](
                [
                    W111Step(
                        'EnterAltScreen; Display("aaaa\\nbbbb")',
                        List[W111Call](
                            [W111Call(2), W111Call(0, 1, 0, 0, "aaaa\nbbbb")]
                        ),
                        "\x1b[?1049h\x1b[?25l\x1b[H\x1b[2Jaaaa\r\nbbbb",
                    ),
                    W111Step(
                        'Resize(6,2); Display("aaaa\\nbbbb")',
                        List[W111Call](
                            [W111Call(21, 6, 2), W111Call(0, 1, 0, 0, "aaaa\nbbbb")]
                        ),
                        "\x1b[H\x1b[2Jaaaa\r\nbbbb",
                    ),
                ]
            ),
        )
    )

    return cases^


def w111_tab_cases() -> List[W111TabCase]:
    var tab_cases = List[W111TabCase](capacity=9)

    # DefaultTabStops(30)
    tab_cases.append(
        W111TabCase(
            "DefaultTabStops(30)",
            True,
            30,
            0,
            -1,
            -1,
            -1,
            False,
            30,
            List[Int]([0, 8, 16, 24]),
            True,
            W111TabNav(
                -1,
                30,
                List[Int](
                    [
                        0,
                        8,
                        8,
                        8,
                        8,
                        8,
                        8,
                        8,
                        8,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                        29,
                        29,
                        29,
                        29,
                        29,
                        29,
                        30,
                    ]
                ),
                List[Int](
                    [
                        -1,
                        0,
                        0,
                        0,
                        0,
                        0,
                        0,
                        0,
                        0,
                        0,
                        8,
                        8,
                        8,
                        8,
                        8,
                        8,
                        8,
                        8,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                    ]
                ),
                24,
                29,
                0,
                5,
                16,
            ),
            0,
            0,
        ),
    )

    # NewTabStops(20,4)
    tab_cases.append(
        W111TabCase(
            "NewTabStops(20,4)",
            True,
            20,
            4,
            -1,
            -1,
            -1,
            False,
            20,
            List[Int]([0, 4, 8, 12, 16]),
            True,
            W111TabNav(
                -1,
                20,
                List[Int](
                    [
                        0,
                        4,
                        4,
                        4,
                        4,
                        8,
                        8,
                        8,
                        8,
                        12,
                        12,
                        12,
                        12,
                        16,
                        16,
                        16,
                        16,
                        19,
                        19,
                        19,
                        19,
                        20,
                    ]
                ),
                List[Int](
                    [
                        -1,
                        0,
                        0,
                        0,
                        0,
                        0,
                        4,
                        4,
                        4,
                        4,
                        8,
                        8,
                        8,
                        8,
                        12,
                        12,
                        12,
                        12,
                        16,
                        16,
                        16,
                        16,
                    ]
                ),
                12,
                19,
                0,
                5,
                12,
            ),
            0,
            0,
        ),
    )

    # Set(3) Reset(8)
    tab_cases.append(
        W111TabCase(
            "Set(3) Reset(8)",
            True,
            30,
            0,
            3,
            8,
            -1,
            False,
            30,
            List[Int]([0, 3, 16, 24]),
            True,
            W111TabNav(
                -1,
                30,
                List[Int](
                    [
                        0,
                        3,
                        3,
                        3,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                        29,
                        29,
                        29,
                        29,
                        29,
                        29,
                        30,
                    ]
                ),
                List[Int](
                    [
                        -1,
                        0,
                        0,
                        0,
                        0,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        3,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        16,
                        24,
                        24,
                        24,
                        24,
                        24,
                        24,
                    ]
                ),
                24,
                29,
                0,
                5,
                16,
            ),
            0,
            0,
        ),
    )

    # Resize(50)
    tab_cases.append(
        W111TabCase(
            "Resize(50)",
            False,
            0,
            0,
            -1,
            -1,
            50,
            False,
            50,
            List[Int]([0, 3, 16, 24, 32, 40, 48]),
            False,
            W111TabNav(
                0,
                0,
                List[Int](),
                List[Int](),
                0,
                0,
                0,
                0,
                0,
            ),
            0,
            0,
        ),
    )

    # Resize(10)
    tab_cases.append(
        W111TabCase(
            "Resize(10)",
            False,
            0,
            0,
            -1,
            -1,
            10,
            False,
            10,
            List[Int]([0, 3]),
            False,
            W111TabNav(
                0,
                0,
                List[Int](),
                List[Int](),
                0,
                0,
                0,
                0,
                0,
            ),
            0,
            0,
        ),
    )

    # Clear()
    tab_cases.append(
        W111TabCase(
            "Clear()",
            False,
            0,
            0,
            -1,
            -1,
            -1,
            True,
            10,
            List[Int](),
            True,
            W111TabNav(
                -1,
                10,
                List[Int]([9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 10]),
                List[Int]([-1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
                9,
                9,
                0,
                5,
                0,
            ),
            0,
            0,
        ),
    )

    # Resize(20) after Clear
    tab_cases.append(
        W111TabCase(
            "Resize(20) after Clear",
            False,
            0,
            0,
            -1,
            -1,
            20,
            False,
            20,
            List[Int]([16]),
            False,
            W111TabNav(
                0,
                0,
                List[Int](),
                List[Int](),
                0,
                0,
                0,
                0,
                0,
            ),
            0,
            0,
        ),
    )

    # DefaultTabStops(0)
    tab_cases.append(
        W111TabCase(
            "DefaultTabStops(0)",
            True,
            0,
            0,
            -1,
            -1,
            -1,
            False,
            0,
            List[Int](),
            False,
            W111TabNav(
                0,
                0,
                List[Int](),
                List[Int](),
                0,
                0,
                0,
                0,
                0,
            ),
            0,
            0,
        ),
    )

    # DefaultTabStops(1)
    tab_cases.append(
        W111TabCase(
            "DefaultTabStops(1)",
            True,
            1,
            0,
            -1,
            -1,
            -1,
            False,
            1,
            List[Int]([0]),
            True,
            W111TabNav(
                -1,
                1,
                List[Int]([0, 0, 1]),
                List[Int]([-1, 0, 0]),
                0,
                0,
                0,
                5,
                0,
            ),
            0,
            0,
        ),
    )

    return tab_cases^
