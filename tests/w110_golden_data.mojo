"""GENERATED FILE — do not edit by hand.

Goldens for the W1.10 tests (task W1.10, 00 §4.16-§4.17), converted from
the ultraviolet goldens checked in under tests/goldens/ultraviolet/ (see
tests/goldens/README.md for provenance). Regenerate with
`python3 tools/goldens/gen_w110_data.py`.

Profile ints mirror tui.term.color (NoTTY 1, Ascii 2, ANSI 3, ANSI256 4,
TrueColor 5). `caps` is the golden capability-name list for the setup's TERM
(xtermCaps cross-check, TERM-154). Step `kind` decodes the upstream
generator's op label: draw (wrap flag set for the wrapped-draw goldens),
render, resize (renderer + frame), resize_frame, resize_render, erase_render,
redraw, prepend (text from the generator source). Screen steps drive
tui.term.screen (display / insert_above).
"""


from std.collections import List


struct W110Setup(Copyable, Movable):
    var term: String
    var profile: Int
    var term_w: Int
    var term_h: Int
    var frame_w: Int
    var frame_h: Int
    var fullscreen: Bool
    var scroll_optim: Bool
    var hard_tabs: Bool
    var backspace: Bool
    var map_newline: Bool
    var grapheme: Bool
    var caps: List[String]

    def __init__(
        out self,
        term: String,
        profile: Int,
        term_w: Int,
        term_h: Int,
        frame_w: Int,
        frame_h: Int,
        fullscreen: Bool,
        scroll_optim: Bool,
        hard_tabs: Bool,
        backspace: Bool,
        map_newline: Bool,
        grapheme: Bool,
        var caps: List[String],
    ):
        self.term = term
        self.profile = profile
        self.term_w = term_w
        self.term_h = term_h
        self.frame_w = frame_w
        self.frame_h = frame_h
        self.fullscreen = fullscreen
        self.scroll_optim = scroll_optim
        self.hard_tabs = hard_tabs
        self.backspace = backspace
        self.map_newline = map_newline
        self.grapheme = grapheme
        self.caps = caps^


struct W110Step(Copyable, ImplicitlyCopyable, Movable):
    var op: String
    var kind: String
    var has_frame: Bool
    var frame: String
    var wrap: Bool
    var text: String
    var w: Int
    var h: Int
    var fh: Int
    var out: String
    var cur_x: Int
    var cur_y: Int

    def __init__(
        out self,
        op: String,
        kind: String,
        has_frame: Bool,
        frame: String,
        wrap: Bool,
        text: String,
        w: Int,
        h: Int,
        fh: Int,
        out_: String,
        cur_x: Int,
        cur_y: Int,
    ):
        self.op = op
        self.kind = kind
        self.has_frame = has_frame
        self.frame = frame
        self.wrap = wrap
        self.text = text
        self.w = w
        self.h = h
        self.fh = fh
        self.out = out_
        self.cur_x = cur_x
        self.cur_y = cur_y


struct W110Case(Copyable, Movable):
    var name: String
    var setup: W110Setup
    var steps: List[W110Step]

    def __init__(
        out self, name: String, var setup: W110Setup, var steps: List[W110Step]
    ):
        self.name = name
        self.setup = setup^
        self.steps = steps^


struct W110ScreenStep(Copyable, ImplicitlyCopyable, Movable):
    var op: String
    var kind: String
    var text: String
    var out: String

    def __init__(out self, op: String, kind: String, text: String, out_: String):
        self.op = op
        self.kind = kind
        self.text = text
        self.out = out_


struct W110ScreenCase(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var steps: List[W110ScreenStep]

    def __init__(
        out self,
        name: String,
        width: Int,
        height: Int,
        var steps: List[W110ScreenStep],
    ):
        self.name = name
        self.width = width
        self.height = height
        self.steps = steps^


def w110_cases() raises -> List[W110Case]:
    var cases = List[W110Case]()
    var setup_0 = W110Setup(
        "xterm-256color",
        5,
        10,
        5,
        10,
        5,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_up_one",
            setup_0^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "Lorem ipsum dolor sit amet, consectetur adipiscing elit."
                            " Vivamus at ornare risus, quis lobortis magna."
                        ),
                        True,
                        "",
                        0,
                        0,
                        0,
                        (
                            "\x1b[H\x1b[2JLorem ipsu\r\nm dolor si\r\nt amet,"
                            " co\r\nnsectetur\r\nadipiscin\x1b[?7lg\x1b[?7h"
                        ),
                        9,
                        4,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "m dolor sit amet, consectetur adipiscing elit. Vivamus at"
                            " ornare risus, quis lobortis magna."
                        ),
                        True,
                        "",
                        0,
                        0,
                        0,
                        "\r\n elit. Vi\x1b[?7lv\x1b[?7h",
                        9,
                        4,
                    ),
                ]
            ),
        )
    )
    var setup_1 = W110Setup(
        "xterm-256color",
        5,
        10,
        5,
        10,
        5,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_up_two",
            setup_1^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "Lorem ipsum dolor sit amet, consectetur adipiscing elit."
                            " Vivamus at ornare risus, quis lobortis magna."
                        ),
                        True,
                        "",
                        0,
                        0,
                        0,
                        (
                            "\x1b[H\x1b[2JLorem ipsu\r\nm dolor si\r\nt amet,"
                            " co\r\nnsectetur\r\nadipiscin\x1b[?7lg\x1b[?7h"
                        ),
                        9,
                        4,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "t amet, consectetur adipiscing elit. Vivamus at ornare"
                            " risus, quis lobortis magna."
                        ),
                        True,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1b[2S\x1bM elit. Viv\r\namus at o\x1b[?7lr\x1b[?7h",
                        9,
                        4,
                    ),
                ]
            ),
        )
    )
    var setup_2 = W110Setup(
        "xterm-256color",
        5,
        10,
        5,
        10,
        5,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_insert_line",
            setup_2^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "ABC\nDEF\nGHI\n",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2JABC\r\nDEF\r\nGHI",
                        3,
                        2,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "ABC\n\nDEF\nGHI",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1bM\x1b[L",
                        0,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_3 = W110Setup(
        "xterm-256color",
        5,
        10,
        6,
        10,
        6,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_delete_line",
            setup_3^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nBBB\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2JAAA\r\nBBB\r\nCCC\r\nDDD\r\nEEE\r\nFFF",
                        3,
                        5,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\n\x1b[M",
                        0,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_4 = W110Setup(
        "xterm-256color",
        5,
        10,
        6,
        10,
        6,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_down_top",
            setup_4^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "111\n222\n333\n444\n555\n666",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2J111\r\n222\r\n333\r\n444\r\n555\r\n666",
                        3,
                        5,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "000\n111\n222\n333\n444\n555",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1bM000",
                        3,
                        0,
                    ),
                ]
            ),
        )
    )
    var setup_5 = W110Setup(
        "xterm-256color",
        5,
        16,
        8,
        16,
        8,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_log_tail",
            setup_5^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "line 00 content\nline 01 content\nline 02 content\nline 03"
                            " content\nline 04 content\nline 05 content\nline 06"
                            " content\nline 07 content"
                        ),
                        False,
                        "",
                        0,
                        0,
                        0,
                        (
                            "\x1b[H\x1b[2Jline 00 content\r\nline 01 content\r\nline 02"
                            " content\r\nline 03 content\r\nline 04 content\r\nline 05"
                            " content\r\nline 06 content\r\nline 07 content"
                        ),
                        15,
                        7,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "line 03 content\nline 04 content\nline 05 content\nline 06"
                            " content\nline 07 content\nline 08 content\nline 09"
                            " content\nline 10 content"
                        ),
                        False,
                        "",
                        0,
                        0,
                        0,
                        (
                            "\r\x1b[3S\x1b[6dline 08 content\r\nline 09 content\r\nline"
                            " 10 content"
                        ),
                        15,
                        7,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        (
                            "line 06 content\nline 07 content\nline 08 content\nline 09"
                            " content\nline 10 content\nline 11 content\nline 12"
                            " content\nline 13 content"
                        ),
                        False,
                        "",
                        0,
                        0,
                        0,
                        (
                            "\r\x1b[3S\x1b[6dline 11 content\r\nline 12 content\r\nline"
                            " 13 content"
                        ),
                        15,
                        7,
                    ),
                ]
            ),
        )
    )
    var setup_6 = W110Setup(
        "xterm-256color",
        5,
        10,
        6,
        10,
        6,
        True,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_scroll_optim_off",
            setup_6^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nBBB\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2JAAA\r\nBBB\r\nCCC\r\nDDD\r\nEEE\r\nFFF",
                        3,
                        5,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1b[J\x1b[2dCCC\r\nDDD\r\nEEE\r\nFFF",
                        3,
                        4,
                    ),
                ]
            ),
        )
    )
    var setup_7 = W110Setup(
        "dumb", 5, 10, 6, 10, 6, True, True, False, False, False, False, List[String]()
    )
    cases.append(
        W110Case(
            "full_scroll_dumb_term",
            setup_7^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nBBB\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2JAAA\r\nBBB\r\nCCC\r\nDDD\r\nEEE\r\nFFF",
                        3,
                        5,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\n\x1b[M",
                        0,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_8 = W110Setup(
        "linux",
        5,
        10,
        6,
        10,
        6,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "HPA", "CHA", "ECH", "ICH"]),
    )
    cases.append(
        W110Case(
            "full_scroll_linux_term",
            setup_8^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "111\n222\n333\n444\n555\n666",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2J111\r\n222\r\n333\r\n444\r\n555\r\n666",
                        3,
                        5,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "333\n444\n555\n666\n777\n888",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\n\n\x1bM777\r\n888",
                        3,
                        5,
                    ),
                ]
            ),
        )
    )
    var setup_9 = W110Setup(
        "xterm-256color",
        5,
        10,
        5,
        10,
        5,
        False,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_scroll_optim_ignored",
            setup_9^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "AAA\nBBB\nCCC\nDDD\nEEE",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\rAAA\r\nBBB\r\nCCC\r\nDDD\r\nEEE",
                        3,
                        4,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "BBB\nCCC\nDDD\nEEE\nFFF",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1b[4ABBB\r\nCCC\r\nDDD\r\nEEE\r\nFFF",
                        3,
                        4,
                    ),
                ]
            ),
        )
    )
    var setup_10 = W110Setup(
        "xterm-256color",
        5,
        10,
        3,
        10,
        3,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_resize_grow_shrink",
            setup_10^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abc\ndef\nghi",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef\r\nghi",
                        3,
                        2,
                    ),
                    W110Step(
                        "Resize(12,4) frame 12x4 (no render)",
                        "resize",
                        False,
                        "",
                        False,
                        "",
                        12,
                        4,
                        4,
                        "",
                        -1,
                        -1,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abc\ndef\nghi\njkl",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef\r\nghi\r\njkl",
                        3,
                        3,
                    ),
                    W110Step(
                        "Resize(6,2) frame 6x2 (no render)",
                        "resize",
                        False,
                        "",
                        False,
                        "",
                        6,
                        2,
                        2,
                        "",
                        -1,
                        -1,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abc\ndef",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_11 = W110Setup(
        "xterm-256color",
        5,
        10,
        3,
        10,
        3,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_resize_same_size",
            setup_11^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abc\ndef",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                    W110Step(
                        "Resize(10,3) frame 10x3 (no render)",
                        "resize",
                        False,
                        "",
                        False,
                        "",
                        10,
                        3,
                        3,
                        "",
                        -1,
                        -1,
                    ),
                    W110Step(
                        "Render after same-size Resize",
                        "render",
                        False,
                        "",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "",
                        -1,
                        -1,
                    ),
                ]
            ),
        )
    )
    var setup_12 = W110Setup(
        "xterm-256color",
        5,
        10,
        3,
        10,
        3,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_resize_no_touches",
            setup_12^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abc\ndef",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                    W110Step(
                        "Resize(12,3) renderer only; Render",
                        "resize_render",
                        False,
                        "",
                        False,
                        "",
                        12,
                        3,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_13 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        2,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_grow",
            setup_13^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\raaa\r\nbbb",
                        3,
                        1,
                    ),
                    W110Step(
                        "frame buffer Resize(10,4)",
                        "resize_frame",
                        False,
                        "",
                        False,
                        "",
                        10,
                        4,
                        0,
                        "",
                        3,
                        1,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb\nccc\nddd",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\nccc\r\nddd\r",
                        0,
                        3,
                    ),
                ]
            ),
        )
    )
    var setup_14 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        4,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_shrink",
            setup_14^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb\nccc\nddd",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\raaa\r\nbbb\r\nccc\r\nddd",
                        3,
                        3,
                    ),
                    W110Step(
                        "frame buffer Resize(10,2)",
                        "resize_frame",
                        False,
                        "",
                        False,
                        "",
                        10,
                        2,
                        0,
                        "",
                        3,
                        3,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1bM\x1b[J\x1bM",
                        0,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_15 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        4,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_shrink_and_narrow",
            setup_15^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb\nccc\nddd",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\raaa\r\nbbb\r\nccc\r\nddd",
                        3,
                        3,
                    ),
                    W110Step(
                        "Resize(8,10) frame 8x2 (no render)",
                        "resize",
                        False,
                        "",
                        False,
                        "",
                        8,
                        10,
                        2,
                        "",
                        3,
                        3,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1bM\x1b[J\x1b[2A\x1b[Kaaa\r\n\x1b[Kbbb\r",
                        0,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_16 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        3,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_collapse_to_zero",
            setup_16^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "aaa\nbbb\nccc",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\raaa\r\nbbb\r\nccc",
                        3,
                        2,
                    ),
                    W110Step(
                        "frame buffer Resize(10,0)",
                        "resize_frame",
                        False,
                        "",
                        False,
                        "",
                        10,
                        0,
                        0,
                        "",
                        3,
                        2,
                    ),
                    W110Step(
                        "Render 0-row frame",
                        "render",
                        False,
                        "",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\r\x1b[2A\x1b[J",
                        0,
                        0,
                    ),
                    W110Step(
                        "frame buffer Resize(10,2)",
                        "resize_frame",
                        False,
                        "",
                        False,
                        "",
                        10,
                        2,
                        0,
                        "",
                        0,
                        0,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "xxx\nyyy",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "xxx\r\nyyy",
                        3,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_17 = W110Setup(
        "xterm-256color",
        5,
        12,
        10,
        12,
        3,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_resize_width",
            setup_17^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "ab日本\n❤️ok\nplain",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\r\x1b[Kab日本\x1b[?7h\x1b[7G\x1b[?7l\r\n\x1b[K❤️ok\x1b[?7h\x1b[4G\r\nplain",
                        5,
                        2,
                    ),
                    W110Step(
                        "Resize(10,10) frame 10x3 (no render)",
                        "resize",
                        False,
                        "",
                        False,
                        "",
                        10,
                        10,
                        3,
                        "",
                        5,
                        2,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "ab日本\n❤️ok\nplain",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\r\x1b[2A\x1b[Kab日本\x1b[?7h\x1b[7G\x1b[?7l\r\n\x1b[K❤️ok\x1b[?7h\x1b[4G\r\n\x1b[Kplain\r",
                        0,
                        2,
                    ),
                ]
            ),
        )
    )
    var setup_18 = W110Setup(
        "xterm-256color",
        5,
        10,
        3,
        10,
        3,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_wide_chars",
            setup_18^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "日本語\nab😀cd\nplain",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2J\x1b[?7l\x1b[K日本語\x1b[?7h\x1b[1;7H\x1b[?7l\r\n\x1b[Kab😀cd\x1b[?7h\x1b[2;7H\r\nplain",
                        5,
                        2,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "日本語\nab😀ce\nplaiN",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\x1b[H\x1b[K日本語\x1b[?7h\x1b[1;7H\x1b[?7l\r\n\x1b[Kab😀ce\x1b[?7h\x1b[2;7H\n\x1b[5GN",
                        5,
                        2,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "日X語\nab😀ce\nplaiN",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\x1b[H\x1b[K日X語\x1b[?7h\x1b[1;6H\x1b[?7l\r\n\x1b[Kab😀ce\x1b[?7h\x1b[2;7H",
                        6,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_19 = W110Setup(
        "xterm-256color",
        5,
        10,
        3,
        10,
        3,
        True,
        True,
        False,
        False,
        False,
        True,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_wide_chars_grapheme",
            setup_19^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "日本語\nab👍🏽cd\n❤️x",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2J\x1b[K日本語\r\n\x1b[Kab👍🏽cd\r\n\x1b[K❤️x",
                        3,
                        2,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "日本語\nab👍🏽ce\n❤️y",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[K日本語\r\n\x1b[Kab👍🏽ce\r\n\x1b[K❤️y",
                        3,
                        2,
                    ),
                ]
            ),
        )
    )
    var setup_20 = W110Setup(
        "xterm-256color",
        5,
        6,
        2,
        6,
        2,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_drift_row_no_wrap",
            setup_20^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "a❤️bcd\nxyz",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2J\x1b[?7l\x1b[Ka❤️bcd\x1b[?7h\x1b[1;6H\r\nxyz",
                        3,
                        1,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "a❤️bce\nxyz",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\x1b[H\x1b[Ka❤️bce\x1b[?7h\x1b[1;6H",
                        5,
                        0,
                    ),
                ]
            ),
        )
    )
    var setup_21 = W110Setup(
        "xterm-256color",
        5,
        5,
        2,
        5,
        2,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_wide_clipped_at_margin",
            setup_21^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abcd日\nxy",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabcd\r\nxy",
                        2,
                        1,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abcd日\nxz",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\rxz",
                        2,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_22 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        3,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_wide_drift",
            setup_22^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "a日b\nc❤️d\nefg",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\r\x1b[Ka日b\x1b[?7h\x1b[5G\x1b[?7l\r\n\x1b[Kc❤️d\x1b[?7h\x1b[4G\r\nefg",
                        3,
                        2,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "a日B\nc❤️D\nefG",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[?7l\r\x1b[2A\x1b[Ka日B\x1b[?7h\x1b[5G\x1b[?7l\r\n\x1b[Kc❤️D\x1b[?7h\x1b[4G\n\x1b[DG",
                        3,
                        2,
                    ),
                ]
            ),
        )
    )
    var setup_23 = W110Setup(
        "xterm-256color",
        5,
        10,
        3,
        10,
        3,
        True,
        True,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "full_erase_redraw",
            setup_23^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "abc\ndef",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                    W110Step(
                        "Erase; Render",
                        "erase_render",
                        False,
                        "",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                    W110Step(
                        "Redraw",
                        "redraw",
                        False,
                        "",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\x1b[H\x1b[2Jabc\r\ndef",
                        3,
                        1,
                    ),
                ]
            ),
        )
    )
    var setup_24 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        2,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_prepend_one_line",
            setup_24^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "frame1\nframe2",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\rframe1\r\nframe2",
                        6,
                        1,
                    ),
                    W110Step(
                        'PrependString("above"); Render',
                        "prepend",
                        False,
                        "",
                        False,
                        "above",
                        0,
                        0,
                        0,
                        "\r\n\x1b[2A\x1b[Labove\r\n",
                        0,
                        0,
                    ),
                ]
            ),
        )
    )
    var setup_25 = W110Setup(
        "xterm-256color",
        5,
        10,
        10,
        10,
        2,
        False,
        False,
        False,
        False,
        False,
        False,
        List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]),
    )
    cases.append(
        W110Case(
            "inline_prepend_lines",
            setup_25^,
            List[W110Step](
                [
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "frame1\nframe2",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\rframe1\r\nframe2",
                        6,
                        1,
                    ),
                    W110Step(
                        "PrependString(3 lines, one 25 wide); Render",
                        "prepend",
                        False,
                        "",
                        False,
                        "first\n0123456789012345678901234\nthird",
                        0,
                        0,
                        0,
                        "\r\n\n\n\n\n\x1b[6A\x1b[5Lfirst\r\n0123456789012345678901234\r\nthird\r\n",
                        0,
                        0,
                    ),
                    W110Step(
                        'PrependString("") no-op; Render',
                        "prepend",
                        False,
                        "",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "",
                        0,
                        0,
                    ),
                    W110Step(
                        "draw+render",
                        "draw",
                        True,
                        "frame1\nFRAME2",
                        False,
                        "",
                        0,
                        0,
                        0,
                        "\nFRAME",
                        5,
                        1,
                    ),
                ]
            ),
        )
    )
    return cases^


def w110_screen_cases() raises -> List[W110ScreenCase]:
    var cases = List[W110ScreenCase]()
    cases.append(
        W110ScreenCase(
            "insert_above",
            10,
            3,
            List[W110ScreenStep](
                [
                    W110ScreenStep(
                        'Display("frame1\\nframe2")',
                        "display",
                        "frame1\nframe2",
                        "\r\x1b[Jframe1\r\nframe2",
                    ),
                    W110ScreenStep(
                        'InsertAbove("log line\\nsecond")',
                        "insert_above",
                        "log line\nsecond",
                        "\r\x1b[B\n\n\x1b[4A\x1b[2Llog line\x1b[K\r\nsecond\x1b[K\r\n",
                    ),
                    W110ScreenStep('InsertAbove("")', "insert_above", "", ""),
                    W110ScreenStep(
                        "InsertAbove(long line wider than screen)",
                        "insert_above",
                        "0123456789abcdefghijXYZ",
                        "\r\x1b[2B\n\n\n\x1b[5A\x1b[3L0123456789abcdefghijXYZ\x1b[K\r\n",
                    ),
                    W110ScreenStep(
                        'Display("frame1\\nframe3")',
                        "display",
                        "frame1\nframe3",
                        "\n\x1b[5C3",
                    ),
                ]
            ),
        )
    )
    return cases^
