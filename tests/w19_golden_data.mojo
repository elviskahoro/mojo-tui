"""GENERATED FILE — do not edit by hand.

Goldens for the W1.9 tests (task W1.9, 00 §4.14-§4.15), converted from the
ultraviolet renderer goldens checked in under
tests/goldens/ultraviolet/renderer/ (see tests/goldens/README.md for
provenance). Regenerate with `python3 tools/goldens/gen_w19_data.py`.

Profile ints mirror tui.term.color (NoTTY 1, Ascii 2, ANSI 3, ANSI256 4,
TrueColor 5). `caps` is the golden capability-name list for the setup's TERM
(xtermCaps cross-check, TERM-154).
"""


from std.collections import List


struct W19Setup(Copyable, Movable):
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


struct W19Step(Copyable, Movable, ImplicitlyCopyable):
    var op: String
    var has_frame: Bool
    var frame: String
    var out: String
    var cur_x: Int
    var cur_y: Int

    def __init__(
        out self,
        op: String,
        has_frame: Bool,
        frame: String,
        out_: String,
        cur_x: Int,
        cur_y: Int,
    ):
        self.op = op
        self.has_frame = has_frame
        self.frame = frame
        self.out = out_
        self.cur_x = cur_x
        self.cur_y = cur_y


struct W19Case(Copyable, Movable):
    var name: String
    var setup: W19Setup
    var steps: List[W19Step]

    def __init__(
        out self, name: String, var setup: W19Setup, var steps: List[W19Step]
    ):
        self.name = name
        self.setup = setup^
        self.steps = steps^


struct W19MoveCase(Copyable, Movable, ImplicitlyCopyable):
    var config: String
    var term: String
    var relative: Bool
    var tabs: Bool
    var backspace: Bool
    var primed: Bool
    var from_x: Int
    var from_y: Int
    var to_x: Int
    var to_y: Int
    var out: String
    var cur_x: Int
    var cur_y: Int

    def __init__(
        out self,
        config: String,
        term: String,
        relative: Bool,
        tabs: Bool,
        backspace: Bool,
        primed: Bool,
        from_x: Int,
        from_y: Int,
        to_x: Int,
        to_y: Int,
        out_: String,
        cur_x: Int,
        cur_y: Int,
    ):
        self.config = config
        self.term = term
        self.relative = relative
        self.tabs = tabs
        self.backspace = backspace
        self.primed = primed
        self.from_x = from_x
        self.from_y = from_y
        self.to_x = to_x
        self.to_y = to_y
        self.out = out_
        self.cur_x = cur_x
        self.cur_y = cur_y


struct W19CapCase(Copyable, Movable):
    var term: String
    var caps: List[String]

    def __init__(out self, term: String, var caps: List[String]):
        self.term = term
        self.caps = caps^


def w19_cases() raises -> List[W19Case]:
    var cases = List[W19Case]()
    var setup = W19Setup("xterm-256color", 5, 10, 4, 10, 4, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_first_frame", setup^, List[W19Step](W19Step("draw+render", True, "Hello\nWorld", "\x1b[H\x1b[2JHello\r\nWorld", 5, 1))))
    var setup = W19Setup("xterm-256color", 5, 5, 3, 5, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_diagonal_cells", setup^, List[W19Step](W19Step("draw+render", True, "X\n X\n  X", "\x1b[H\x1b[2JX\nX\nX", 3, 2))))
    var setup = W19Setup("xterm-256color", 5, 10, 3, 10, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_no_change_noop", setup^, List[W19Step](W19Step("draw+render", True, "same", "\x1b[H\x1b[2Jsame", 4, 0), W19Step("Render again with nothing touched", False, "", "", 4, 0), W19Step("draw+render", True, "same", "", 4, 0))))
    var setup = W19Setup("xterm-256color", 5, 10, 4, 10, 4, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_single_cell_change", setup^, List[W19Step](W19Step("draw+render", True, "Hello\nWorld", "\x1b[H\x1b[2JHello\r\nWorld", 5, 1), W19Step("draw+render", True, "Hello\nWorLd", "\x1b[4GLd", 5, 1), W19Step("draw+render", True, "Hello\nWorLd!", "!", 6, 1))))
    var setup = W19Setup("xterm-256color", 5, 10, 2, 10, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_erase_to_eol", setup^, List[W19Step](W19Step("draw+render", True, "\nABCEFGHIJK", "\x1b[H\x1b[2J\nABCEFGHIJ\x1b[?7lK\x1b[?7h", 9, 1), W19Step("draw+render", True, "\nABCE      ", "\x1b[5G\x1b[K", 4, 1))))
    var setup = W19Setup("xterm-256color", 5, 20, 2, 20, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_erase_to_bol", setup^, List[W19Step](W19Step("draw+render", True, "ABCDEFGHIJKLMNOPQRST", "\x1b[H\x1b[2JABCDEFGHIJKLMNOPQRST", 20, 0), W19Step("draw+render", True, "               PQRST", "\r\x1b[15G\x1b[1K P", 16, 0))))
    var setup = W19Setup("xterm-256color", 5, 12, 3, 12, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_styled_blank_not_clearable", setup^, List[W19Step](W19Step("draw+render", True, "ABCDEFGHIJKL\nABCDEFGHIJKL\nABCDEFGHIJKL", "\x1b[H\x1b[2JABCDEFGHIJKL\r\nABCDEFGHIJKL\r\nABCDEFGHIJK\x1b[?7lL\x1b[?7h", 11, 2), W19Step("draw+render", True, "AB\x1b[4m          \x1b[m\nAB\x1b[7m          \x1b[m\nAB\x1b]8;;http://x\x07          \x1b]8;;\x07", "\x1b[HAB\x1b[4m          \x1b[m\r\nAB\x1b[7m          \x1b[m\r\nAB\x1b]8;;http://x\x07         \x1b[?7l \x1b[?7h\x1b]8;;\x07", 11, 2))))
    var setup = W19Setup("xterm-256color", 5, 12, 2, 12, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_bg_blank_clear", setup^, List[W19Step](W19Step("draw+render", True, "ABCDEFGHIJKL", "\x1b[H\x1b[2JABCDEFGHIJKL", 12, 0), W19Step("draw+render", True, "AB\x1b[44m          \x1b[m", "\rAB\x1b[44m\x1b[K\x1b[m", 2, 0))))
    var setup = W19Setup("xterm-256color", 5, 40, 1, 40, 1, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_ech_xterm", setup^, List[W19Step](W19Step("draw+render", True, "XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX", "\x1b[H\x1b[2JXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX\x1b[?7lX\x1b[?7h", 39, 0), W19Step("draw+render", True, "XX                              XXXXXXXX", "\rXX\x1b[30X", 2, 0))))
    var setup = W19Setup("xterm-256color", 5, 20, 1, 20, 1, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_ech_short_run", setup^, List[W19Step](W19Step("draw+render", True, "XXXXXXXXXXXXXXXXXXXX", "\x1b[H\x1b[2JXXXXXXXXXXXXXXXXXXX\x1b[?7lX\x1b[?7h", 19, 0), W19Step("draw+render", True, "XX   XXXXXXXXXXXXXXX", "\rXX   ", 5, 0))))
    var setup = W19Setup("dumb", 5, 40, 1, 40, 1, True, True, False, False, False, False, List[String]())
    cases.append(W19Case("full_ech_dumb", setup^, List[W19Step](W19Step("draw+render", True, "XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX", "\x1b[H\x1b[2JXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX\x1b[?7lX\x1b[?7h", 39, 0), W19Step("draw+render", True, "XX                              XXXXXXXX", "\rXX                              ", 32, 0))))
    var setup = W19Setup("kitty", 5, 40, 2, 40, 2, True, True, False, False, False, False, List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_rep_kitty", setup^, List[W19Step](W19Step("draw+render", True, "====================\n----------------------------------------", "\x1b[H\x1b[2J=\x1b[19b\r\n-\x1b[38b\x1b[?7l-\x1b[?7h", 39, 1))))
    var setup = W19Setup("xterm-256color", 5, 40, 2, 40, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_rep_xterm", setup^, List[W19Step](W19Step("draw+render", True, "====================\n----------------------------------------", "\x1b[H\x1b[2J====================\r\n---------------------------------------\x1b[?7l-\x1b[?7h", 39, 1))))
    var setup = W19Setup("xterm-256color", 5, 20, 1, 20, 1, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_insert_chars", setup^, List[W19Step](W19Step("draw+render", True, "abcdefghijklmnop", "\x1b[H\x1b[2Jabcdefghijklmnop", 16, 0), W19Step("draw+render", True, "abXcdefghijklmnop", "\rabXcdefghijklmnop", 17, 0), W19Step("draw+render", True, "abXYZcdefghijklmnop", "\x1b[4GYZcdefghijklmnop", 19, 0), W19Step("draw+render", True, "abXYZcdefghijklmnoQp", "\x1b[DQ\x1b[?7lp\x1b[?7h", 19, 0), W19Step("draw+render", True, "abXYZcdefghijklmnoQp   ", "", 19, 0), W19Step("draw+render", True, "WabXYZcdefghijklmnoQp", "\rWabXYZcdefghijklmno\x1b[?7lQ\x1b[?7h", 19, 0))))
    var setup = W19Setup("dumb", 5, 20, 1, 20, 1, True, True, False, False, False, False, List[String]())
    cases.append(W19Case("full_insert_chars_dumb", setup^, List[W19Step](W19Step("draw+render", True, "abcdefghijklmnop", "\x1b[H\x1b[2Jabcdefghijklmnop", 16, 0), W19Step("draw+render", True, "abXcdefghijklmnop", "\rabX\x1b[4hc\x1b[4l", 4, 0))))
    var setup = W19Setup("xterm-256color", 5, 20, 1, 20, 1, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_delete_chars", setup^, List[W19Step](W19Step("draw+render", True, "abcdefghijklmnopqrs", "\x1b[H\x1b[2Jabcdefghijklmnopqrs", 19, 0), W19Step("draw+render", True, "abdefghijklmnopqrs", "\rabd\x1b[P", 3, 0), W19Step("draw+render", True, "abhijklmnopqrs", "\x1b[Dh\x1b[4P", 3, 0))))
    var setup = W19Setup("xterm-256color", 5, 10, 5, 10, 5, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_clear_bottom_rows", setup^, List[W19Step](W19Step("draw+render", True, "1111\n2222\n3333\n4444\n5555", "\x1b[H\x1b[2J1111\r\n2222\r\n3333\r\n4444\r\n5555", 4, 4), W19Step("draw+render", True, "1111\n2222", "\r\x1b[3d\x1b[J", 0, 2), W19Step("draw+render", True, "1111\n2222\n\n\n5555", "\n\n5555", 4, 4), W19Step("draw+render", False, "", "\x1b[H\x1b[J", 0, 0))))
    var setup = W19Setup("xterm-256color", 5, 20, 3, 20, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_styles", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1mbold\x1b[m \x1b[3;31mit\x1b[m\n\x1b[38;2;148;138;227mpurple\x1b[48;5;236m on\x1b[m\n\x1b[4:3;58;5;9mcurly\x1b[24m \x1b[9mstrike\x1b[m", "\x1b[H\x1b[2J\x1b[1mbold\x1b[m \x1b[31;3mit\x1b[m\r\n\x1b[38;2;148;138;227mpurple\x1b[48;5;236m on\x1b[m\r\n\x1b[58;5;9;4:3mcurly\x1b[24m \x1b[9mstrike\x1b[m", 12, 2), W19Step("draw+render", True, "\x1b[1mbold\x1b[m \x1b[3;32mit\x1b[m\n\x1b[38;2;148;138;227mpurple\x1b[48;5;236m on\x1b[m\n\x1b[4:3;58;5;9mcurly\x1b[24m \x1b[9mstrike\x1b[m", "\x1b[1;6H\x1b[32;3mit\x1b[m", 7, 0))))
    var setup = W19Setup("xterm-256color", 5, 30, 2, 30, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_attrs_all", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1mB\x1b[2mF\x1b[22;3mI\x1b[23;5mL\x1b[25;6mR\x1b[26;7mV\x1b[27;8mC\x1b[28;9mS\x1b[m\n\x1b[4:1ma\x1b[4:2mb\x1b[4:3mc\x1b[4:4md\x1b[4:5me\x1b[24mf", "\x1b[H\x1b[2J\x1b[1mB\x1b[2mF\x1b[22;3mI\x1b[23;5mL\x1b[25;6mR\x1b[7mV\x1b[27;8mC\x1b[28;9mS\x1b[m\r\n\x1b[4ma\x1b[4:2mb\x1b[4:3mc\x1b[4:4md\x1b[4:5me\x1b[mf", 6, 1))))
    var setup = W19Setup("xterm-256color", 5, 20, 2, 20, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_profile_truecolor", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\n\x1b[4;58;2;90;212;230mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", "\x1b[H\x1b[2J\x1b[38;2;252;97;141;1mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\r\n\x1b[58;2;90;212;230;4mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", 7, 1))))
    var setup = W19Setup("xterm-256color", 4, 20, 2, 20, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_profile_ansi256", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\n\x1b[4;58;2;90;212;230mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", "\x1b[H\x1b[2J\x1b[38;5;204;1mred\x1b[m \x1b[48;5;235mbg\x1b[m \x1b[38;5;208morange\x1b[m\r\n\x1b[58;5;80;4mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", 7, 1))))
    var setup = W19Setup("xterm-256color", 3, 20, 2, 20, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_profile_ansi", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\n\x1b[4;58;2;90;212;230mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", "\x1b[H\x1b[2J\x1b[91;1mred\x1b[m \x1b[40mbg\x1b[m \x1b[91morange\x1b[m\r\n\x1b[58;5;14;4mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", 7, 1))))
    var setup = W19Setup("xterm-256color", 2, 20, 2, 20, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_profile_ascii", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\n\x1b[4;58;2;90;212;230mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", "\x1b[H\x1b[2J\x1b[1mred\x1b[m bg orange\r\n\x1b[4mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", 7, 1))))
    var setup = W19Setup("xterm-256color", 1, 20, 2, 20, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_profile_notty", setup^, List[W19Step](W19Step("draw+render", True, "\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\n\x1b[4;58;2;90;212;230mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07", "\x1b[H\x1b[2Jred bg orange\r\nul link", 7, 1))))
    var setup = W19Setup("xterm-256color", 5, 10, 3, 10, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_hyperlinks", setup^, List[W19Step](W19Step("draw+render", True, "\x1b]8;id=7;https://example.com\x07abcdefghij\nklm\x1b]8;;\x07 plain", "\x1b[H\x1b[2J\x1b]8;id=7;https://example.com\x07abcdefghij\x1b]8;;\x07\r\n\x1b]8;id=7;https://example.com\x07klm\x1b]8;;\x07 plain", 9, 1), W19Step("draw+render", True, "\x1b]8;id=7;https://example.com\x07abcdefghij\nklm\x1b]8;;\x07 plaiN", "\x1b[DN", 9, 1))))
    var setup = W19Setup("xterm-256color", 5, 5, 3, 5, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_phantom_cursor", setup^, List[W19Step](W19Step("draw+render", True, "abcde\nfghij", "\x1b[H\x1b[2Jabcde\r\nfghij", 5, 1), W19Step("draw+render", True, "abcdE\nFghij", "\r\x1b[1;5HE\r\nF", 1, 1))))
    var setup = W19Setup("xterm-256color", 5, 5, 2, 5, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_lower_right_corner", setup^, List[W19Step](W19Step("draw+render", True, "abcde\nfghij", "\x1b[H\x1b[2Jabcde\r\nfghi\x1b[?7lj\x1b[?7h", 4, 1), W19Step("draw+render", True, "abcde\nfghiJ", "\x1b[?7lJ\x1b[?7h", 4, 1))))
    var setup = W19Setup("xterm-256color", 5, 5, 2, 5, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_corner_cluster", setup^, List[W19Step](W19Step("draw+render", True, "abcde\nfghié", "\x1b[H\x1b[2Jabcde\r\nfghié\r", 0, 1))))
    var setup = W19Setup("xterm-256color", 5, 5, 3, 5, 3, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_margin_cluster", setup^, List[W19Step](W19Step("draw+render", True, "abcdé\nfg", "\x1b[H\x1b[2Jabcdé\r\nfg", 2, 1))))
    var setup = W19Setup("xterm-256color", 5, 6, 2, 6, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_zero_width_cells", setup^, List[W19Step](W19Step("draw+render", True, "a​b́c\nx", "\x1b[H\x1b[2Ja​b́c\r\nx", 1, 1), W19Step("draw+render", True, "a​b́d\nx", "\x1b[1;3Hd", 3, 0))))
    var setup = W19Setup("xterm-256color", 5, 40, 12, 40, 12, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_far_moves", setup^, List[W19Step](W19Step("draw+render", False, "", "\x1b[H\x1b[2J", 0, 0), W19Step("draw+render", True, "\n\n\n\n\n\n\n\n\n\n                              z", "\x1b[11;31Hz", 31, 10), W19Step("draw+render", True, "a\n\n\n\n\n\n\n\n\n\n                              z", "\x1b[Ha", 1, 0), W19Step("draw+render", True, "a\n                    m\n\n\n\n\n\n\n\n\n                              z", "\x1b[2;21Hm", 21, 1), W19Step("draw+render", True, "a\n                    m\n                   n\n\n\n\n\n\n\n\n                              z", "\n\x1b[2Dn", 20, 2))))
    var setup = W19Setup("xterm-256color", 5, 30, 2, 30, 2, True, True, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_overwrite_move", setup^, List[W19Step](W19Step("draw+render", True, "abcdefghijklmnopqrstuvwxyz", "\x1b[H\x1b[2Jabcdefghijklmnopqrstuvwxyz", 26, 0), W19Step("draw+render", True, "aBcDefgHijklmnopqrstuvwxyz", "\raBcDefgH", 8, 0))))
    var setup = W19Setup("xterm-256color", 5, 30, 2, 30, 2, True, True, True, True, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("full_tabs_backspace", setup^, List[W19Step](W19Step("draw+render", True, "0123456789012345678901234567\nx", "\x1b[H\x1b[2J0123456789012345678901234567\r\nx", 1, 1), W19Step("draw+render", True, "0123456789012345678901234567\n                x", "\x1b[2;16H\x1b[1K x", 17, 1), W19Step("draw+render", True, "0123456789012345678901234567\n               yx", "\b\byx", 17, 1))))
    var setup = W19Setup("xterm-256color", 5, 20, 10, 20, 3, False, False, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("inline_first_frame", setup^, List[W19Step](W19Step("draw+render", True, "Hello, World!\nsecond\nthird", "\rHello, World!\r\nsecond\r\nthird", 5, 2))))
    var setup = W19Setup("xterm-256color", 5, 20, 10, 20, 3, False, False, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("inline_updates", setup^, List[W19Step](W19Step("draw+render", True, "one\ntwo\nthree", "\rone\r\ntwo\r\nthree", 5, 2), W19Step("draw+render", True, "one\ntwO\nthree", "\r\x1bMtwO", 3, 1), W19Step("draw+render", True, "ONE\ntwO\nthreE", "\r\x1b[AONE\n\neE", 5, 2), W19Step("draw+render", True, "one", "\r\x1bM\x1b[J\x1b[Aone", 3, 0))))
    var setup = W19Setup("xterm-256color", 5, 10, 5, 10, 5, False, False, False, False, False, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("inline_scroll_to_bottom", setup^, List[W19Step](W19Step("draw+render", True, "ABC", "\rABC", 3, 0), W19Step("draw+render", True, "XXX", "\rXXX", 3, 0))))
    var setup = W19Setup("xterm-256color", 5, 10, 10, 10, 3, False, False, False, False, True, False, List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"]))
    cases.append(W19Case("inline_map_newline", setup^, List[W19Step](W19Step("draw+render", True, "abc\n   def\n      ghi", "\rabc\n   def\n\x1b[6Cghi", 9, 2), W19Step("draw+render", True, "abc\n   deF\n      ghI", "\x1bM\x1b[4DF\n\x1b[8CI", 9, 2))))
    return cases^


def w19_move_cases() raises -> List[W19MoveCase]:
    var cases = List[W19MoveCase]()
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, True, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute", "xterm-256color", False, False, False, False, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 5, 0, "\x1b[6G", 5, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 0, 5, "\x1b[6d", 0, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 5, 5, 4, 5, "\b", 4, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 5, 5, 1, 5, "\x1b[2G", 1, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 5, 5, 5, 0, "\x1b[1d", 5, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 20, 3, 2, 3, "\x1b[3G", 2, 3))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 20, 3, 17, 3, "\b\b\b", 17, 3))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 12, 4, 12, 9, "\x1b[5B", 12, 9))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 12, 9, 12, 4, "\x1b[5d", 12, 4))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, True, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 5, 0, "\x1b[6G", 5, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 0, 5, "\x1b[6d", 0, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 5, 5, 4, 5, "\b", 4, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 5, 5, 1, 5, "\x1b[2G", 1, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 5, 5, 5, 0, "\x1b[1d", 5, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 20, 3, 2, 3, "\x1b[3G", 2, 3))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 20, 3, 17, 3, "\b\b\b", 17, 3))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 12, 4, 12, 9, "\x1b[5B", 12, 9))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 12, 9, 12, 4, "\x1b[5d", 12, 4))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("xterm absolute tabs+bs", "xterm-256color", False, True, True, False, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, -1, -1, 0, 0, "\r", 0, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, -1, -1, 5, 3, "\r\n\n\n\x1b[5C", 5, 3))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 5, 0, "\x1b[5C", 5, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 0, 5, "\n\n\n\n\n", 0, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 5, 5, 4, 5, "\x1b[D", 4, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 5, 5, 1, 5, "\x1b[4D", 1, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 5, 5, 5, 0, "\x1b[5A", 5, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 9, 0, "\x1b[9C", 9, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 16, 0, "\x1b[16C", 16, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 3, 0, 16, 0, "\x1b[13C", 16, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 20, 3, 2, 3, "\x1b[18D", 2, 3))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 20, 3, 17, 3, "\x1b[3D", 17, 3))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 10, 10, 30, 2, "\x1b[8A\x1b[20C", 30, 2))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 0, 39, 11, "\n\n\n\n\n\n\n\n\n\n\n\x1b[39C", 39, 11))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 39, 11, 0, 0, "\r\x1b[11A", 0, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 12, 4, 12, 9, "\n\n\n\n\n", 12, 9))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 12, 9, 12, 4, "\x1b[5A", 12, 4))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 0, 5, 8, 5, "\x1b[8C", 8, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 16, 5, 8, 5, "\x1b[8D", 8, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, True, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, -1, -1, 0, 0, "\r", 0, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, -1, -1, 5, 3, "\r\n\n\n\x1b[5C", 5, 3))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 5, 0, "\x1b[5C", 5, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 0, 5, "\n\n\n\n\n", 0, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 5, 5, 4, 5, "\x1b[D", 4, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 5, 5, 1, 5, "\x1b[4D", 1, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 5, 5, 5, 0, "\x1b[5A", 5, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 9, 0, "\x1b[9C", 9, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 16, 0, "\x1b[16C", 16, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 3, 0, 16, 0, "\x1b[13C", 16, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 20, 3, 2, 3, "\x1b[18D", 2, 3))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 20, 3, 17, 3, "\x1b[3D", 17, 3))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 10, 10, 30, 2, "\x1b[8A\x1b[20C", 30, 2))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 0, 39, 11, "\n\n\n\n\n\n\n\n\n\n\n\x1b[39C", 39, 11))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 39, 11, 0, 0, "\r\x1b[11A", 0, 0))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 12, 4, 12, 9, "\n\n\n\n\n", 12, 9))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 12, 9, 12, 4, "\x1b[5A", 12, 4))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 0, 5, 8, 5, "\x1b[8C", 8, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 16, 5, 8, 5, "\x1b[8D", 8, 5))
    cases.append(W19MoveCase("xterm relative", "xterm-256color", True, False, False, False, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, -1, -1, 0, 0, "\r", 0, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, -1, -1, 5, 3, "\r\n\n\n\x1b[5C", 5, 3))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 5, 0, "\x1b[5C", 5, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 0, 5, "\n\n\n\n\n", 0, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 5, 5, 4, 5, "\b", 4, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 5, 5, 1, 5, "\x1b[4D", 1, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 5, 5, 5, 0, "\x1b[5A", 5, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 9, 0, "\x1b[9C", 9, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 16, 0, "\x1b[16C", 16, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 3, 0, 16, 0, "\x1b[13C", 16, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 20, 3, 2, 3, "\x1b[18D", 2, 3))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 20, 3, 17, 3, "\b\b\b", 17, 3))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 10, 10, 30, 2, "\x1b[8A\x1b[20C", 30, 2))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 0, 39, 11, "\n\n\n\n\n\n\n\n\n\n\n\x1b[39C", 39, 11))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 39, 11, 0, 0, "\r\x1b[11A", 0, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 12, 4, 12, 9, "\n\n\n\n\n", 12, 9))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 12, 9, 12, 4, "\x1b[5A", 12, 4))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 0, 5, 8, 5, "\x1b[8C", 8, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 16, 5, 8, 5, "\x1b[Z", 8, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, True, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, -1, -1, 0, 0, "\r", 0, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, -1, -1, 5, 3, "\r\n\n\n\x1b[5C", 5, 3))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 5, 0, "\x1b[5C", 5, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 0, 5, "\n\n\n\n\n", 0, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 5, 5, 4, 5, "\b", 4, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 5, 5, 1, 5, "\x1b[4D", 1, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 5, 5, 5, 0, "\x1b[5A", 5, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 9, 0, "\x1b[9C", 9, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 16, 0, "\x1b[16C", 16, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 3, 0, 16, 0, "\x1b[13C", 16, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 20, 3, 2, 3, "\x1b[18D", 2, 3))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 20, 3, 17, 3, "\b\b\b", 17, 3))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 10, 10, 30, 2, "\x1b[8A\x1b[20C", 30, 2))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 0, 39, 11, "\n\n\n\n\n\n\n\n\n\n\n\x1b[39C", 39, 11))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 39, 11, 0, 0, "\r\x1b[11A", 0, 0))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 12, 4, 12, 9, "\n\n\n\n\n", 12, 9))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 12, 9, 12, 4, "\x1b[5A", 12, 4))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 0, 5, 8, 5, "\x1b[8C", 8, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 16, 5, 8, 5, "\x1b[Z", 8, 5))
    cases.append(W19MoveCase("xterm relative tabs+bs", "xterm-256color", True, True, True, False, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, True, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute", "kitty", False, False, False, False, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 5, 0, "\x1b[6`", 5, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 0, 5, "\x1b[6d", 0, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 5, 5, 4, 5, "\x1b[D", 4, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 5, 5, 1, 5, "\x1b[2`", 1, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 5, 5, 5, 0, "\x1b[1d", 5, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 20, 3, 2, 3, "\x1b[3`", 2, 3))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 20, 3, 17, 3, "\x1b[3D", 17, 3))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 12, 4, 12, 9, "\x1b[5B", 12, 9))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 12, 9, 12, 4, "\x1b[5d", 12, 4))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, True, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 5, 0, "\x1b[6`", 5, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 0, 5, "\x1b[6d", 0, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 5, 5, 4, 5, "\x1b[D", 4, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 5, 5, 1, 5, "\x1b[2`", 1, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 5, 5, 5, 0, "\x1b[1d", 5, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 20, 3, 2, 3, "\x1b[3`", 2, 3))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 20, 3, 17, 3, "\x1b[3D", 17, 3))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 12, 4, 12, 9, "\x1b[5B", 12, 9))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 12, 9, 12, 4, "\x1b[5d", 12, 4))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("kitty absolute tabs", "kitty", False, True, False, False, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, True, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("linux absolute", "linux", False, False, False, False, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, True, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, -1, -1, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, -1, -1, 5, 3, "\x1b[4;6H", 5, 3))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 1, 0, "\x1b[1;2H", 1, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 5, 5, 0, 5, "\x1b[6;1H", 0, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 5, 5, 4, 5, "\x1b[6;5H", 4, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 5, 5, 1, 5, "\x1b[6;2H", 1, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 5, 5, 5, 4, "\x1b[5;6H", 5, 4))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 5, 5, 5, 0, "\x1b[1;6H", 5, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 5, 5, 6, 6, "\x1b[7;7H", 6, 6))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 9, 0, "\x1b[1;10H", 9, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 3, 0, 16, 0, "\x1b[1;17H", 16, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 20, 3, 2, 3, "\x1b[4;3H", 2, 3))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 20, 3, 17, 3, "\x1b[4;18H", 17, 3))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 10, 10, 30, 2, "\x1b[3;31H", 30, 2))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 0, 39, 11, "\x1b[12;40H", 39, 11))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 39, 11, 0, 0, "\x1b[H", 0, 0))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 12, 4, 12, 9, "\x1b[10;13H", 12, 9))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 12, 9, 12, 4, "\x1b[5;13H", 12, 4))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 0, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 16, 5, 8, 5, "\x1b[6;9H", 8, 5))
    cases.append(W19MoveCase("dumb absolute", "dumb", False, False, False, False, 35, 0, 0, 1, "\x1b[2;1H", 0, 1))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, -1, -1, 0, 0, "\r", 0, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, -1, -1, 5, 3, "\r\n\n\n\x1b[5C", 5, 3))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 5, 0, "\x1b[5C", 5, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 0, 5, "\n\n\n\n\n", 0, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 5, 5, 4, 5, "\x1b[D", 4, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 5, 5, 1, 5, "\x1b[4D", 1, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 5, 5, 5, 0, "\x1b[5A", 5, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 9, 0, "\x1b[9C", 9, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 16, 0, "\x1b[16C", 16, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 3, 0, 16, 0, "\x1b[13C", 16, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 20, 3, 2, 3, "\x1b[18D", 2, 3))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 20, 3, 17, 3, "\x1b[3D", 17, 3))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 10, 10, 30, 2, "\x1b[8A\x1b[20C", 30, 2))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 0, 39, 11, "\n\n\n\n\n\n\n\n\n\n\n\x1b[39C", 39, 11))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 39, 11, 0, 0, "\r\x1b[11A", 0, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 12, 4, 12, 9, "\n\n\n\n\n", 12, 9))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 12, 9, 12, 4, "\x1b[5A", 12, 4))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 0, 5, 8, 5, "\x1b[8C", 8, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 16, 5, 8, 5, "\x1b[8D", 8, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, True, 35, 0, 0, 1, "\r\n", 0, 1))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, -1, -1, 0, 0, "\r", 0, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, -1, -1, 5, 3, "\r\n\n\n\x1b[5C", 5, 3))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 0, 0, "", 0, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 1, 0, "\x1b[C", 1, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 5, 0, "\x1b[5C", 5, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 0, 1, "\n", 0, 1))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 0, 5, "\n\n\n\n\n", 0, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 5, 5, 0, 5, "\r", 0, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 5, 5, 4, 5, "\x1b[D", 4, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 5, 5, 1, 5, "\x1b[4D", 1, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 5, 5, 5, 4, "\x1bM", 5, 4))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 5, 5, 5, 0, "\x1b[5A", 5, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 5, 5, 6, 6, "\n\x1b[C", 6, 6))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 9, 0, "\x1b[9C", 9, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 16, 0, "\x1b[16C", 16, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 3, 0, 16, 0, "\x1b[13C", 16, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 20, 3, 2, 3, "\x1b[18D", 2, 3))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 20, 3, 17, 3, "\x1b[3D", 17, 3))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 10, 10, 30, 2, "\x1b[8A\x1b[20C", 30, 2))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 0, 39, 11, "\n\n\n\n\n\n\n\n\n\n\n\x1b[39C", 39, 11))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 39, 11, 0, 0, "\r\x1b[11A", 0, 0))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 12, 4, 12, 9, "\n\n\n\n\n", 12, 9))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 12, 9, 12, 4, "\x1b[5A", 12, 4))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 0, 5, 8, 5, "\x1b[8C", 8, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 16, 5, 8, 5, "\x1b[8D", 8, 5))
    cases.append(W19MoveCase("dumb relative", "dumb", True, False, False, False, 35, 0, 0, 1, "\r\n", 0, 1))
    return cases^


def w19_cap_cases() raises -> List[W19CapCase]:
    var cases = List[W19CapCase]()
    cases.append(W19CapCase("xterm", List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("xterm-256color", List[String](["VPA", "CHA", "CBT", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("xterm-ghostty", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("xterm-kitty", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("xterm-rio", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("kitty", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("ghostty", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("contour", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("foot", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("rio", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("st-256color", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("tmux-256color", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("wezterm", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("alacritty", List[String](["VPA", "HPA", "CHA", "CBT", "REP", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("screen", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("screen-256color", List[String](["VPA", "HPA", "CHA", "CHT", "CBT", "ECH", "ICH", "SD", "SU"])))
    cases.append(W19CapCase("linux", List[String](["VPA", "HPA", "CHA", "ECH", "ICH"])))
    cases.append(W19CapCase("vt100", List[String]()))
    cases.append(W19CapCase("dumb", List[String]()))
    cases.append(W19CapCase("", List[String]()))
    cases.append(W19CapCase("rxvt-unicode-256color", List[String]()))
    cases.append(W19CapCase("konsole", List[String]()))
    return cases^
