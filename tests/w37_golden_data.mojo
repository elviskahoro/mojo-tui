"""GENERATED FILE -- do not edit by hand.

Golden cases for tests/test_w37_renderer.mojo (task W3.7, D16).
Source of truth: tests/goldens/bubbletea/program/*.golden and
tests/goldens/bubbletea/print/*.golden (the scenarios whose requirement IDs
intersect 02 s4.11/s4.12). Expected bytes are the committed golden with the
leading program-level startup DECRQM queries (\x1b[?2026$p\x1b[?2027$p,
RT-106) stripped; the driver reproduces the Go generator's setup
(tests/goldens/gen/cmd/bubbletea/programs.go + harness.go: 20x6 default,
TERM=xterm-256color, ANSI256 profile, mapnl, startup resize then start).
print/println_altscreen (RT-049 DEVIATION) is a unit case in the test file
instead. Regenerate with: python3 tools/goldens/gen_w37_data.py

Call opcodes (W37Call.op):
  0 RENDER_FLUSH          spec + flush(False)
  1 RENDER_FLUSH_CLOSING  spec + flush(True)
  2 RENDER_ONLY           spec only (pending view)
  3 CLOSE
  4 RESIZE                a=w b=h
  5 SET_SYNC              a=1/0
  6 SET_WIDTH_METHOD      a=0 wcwidth / 1 grapheme
  7 INSERT_ABOVE          s1
"""


from std.collections import List


struct W37Spec(Copyable, Movable):
    """One declarative View spec (the Go generator's `spec` struct)."""

    var content: String
    var alt_screen: Bool
    var mouse_mode: Int
    var report_focus: Bool
    var disable_bracketed_paste: Bool
    var kb_flags: Int
    var has_cursor: Bool
    var cursor_x: Int
    var cursor_y: Int
    var cursor_shape: Int
    var cursor_blink: Bool
    var cursor_color: Int
    var fg_color: Int
    var bg_color: Int
    var title: String
    var has_progress: Bool
    var progress_state: Int
    var progress_value: Int
    var has_status: Bool
    var status_state: String
    var status_id: String
    var status_app: String
    var status_kind: String
    var status_progress: Int
    var status_has_progress: Bool
    var status_title: String
    var status_message: String

    def __init__(
        out self,
        content: String = "",
        alt_screen: Bool = False,
        mouse_mode: Int = 0,
        report_focus: Bool = False,
        disable_bracketed_paste: Bool = False,
        kb_flags: Int = 0,
        has_cursor: Bool = False,
        cursor_x: Int = 0,
        cursor_y: Int = 0,
        cursor_shape: Int = 0,
        cursor_blink: Bool = True,
        cursor_color: Int = -1,
        fg_color: Int = -1,
        bg_color: Int = -1,
        title: String = "",
        has_progress: Bool = False,
        progress_state: Int = 0,
        progress_value: Int = 0,
        has_status: Bool = False,
        status_state: String = "",
        status_id: String = "",
        status_app: String = "",
        status_kind: String = "",
        status_progress: Int = 0,
        status_has_progress: Bool = False,
        status_title: String = "",
        status_message: String = "",
    ):
        self.content = content.copy()
        self.alt_screen = alt_screen
        self.mouse_mode = mouse_mode
        self.report_focus = report_focus
        self.disable_bracketed_paste = disable_bracketed_paste
        self.kb_flags = kb_flags
        self.has_cursor = has_cursor
        self.cursor_x = cursor_x
        self.cursor_y = cursor_y
        self.cursor_shape = cursor_shape
        self.cursor_blink = cursor_blink
        self.cursor_color = cursor_color
        self.fg_color = fg_color
        self.bg_color = bg_color
        self.title = title.copy()
        self.has_progress = has_progress
        self.progress_state = progress_state
        self.progress_value = progress_value
        self.has_status = has_status
        self.status_state = status_state.copy()
        self.status_id = status_id.copy()
        self.status_app = status_app.copy()
        self.status_kind = status_kind.copy()
        self.status_progress = status_progress
        self.status_has_progress = status_has_progress
        self.status_title = status_title.copy()
        self.status_message = status_message.copy()


struct W37Call(Copyable, Movable):
    var op: Int
    var a: Int
    var b: Int
    var s1: String
    var spec: W37Spec

    def __init__(
        out self,
        op: Int,
        a: Int = 0,
        b: Int = 0,
        s1: String = "",
        spec: W37Spec = W37Spec(),
    ):
        self.op = op
        self.a = a
        self.b = b
        self.s1 = s1.copy()
        self.spec = spec.copy()


@fieldwise_init
struct W37Case(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var no_input: Bool
    var expected: String
    var calls: List[W37Call]


def w37_cases() -> List[W37Case]:
    var cases = List[W37Case](capacity=39)

    cases.append(
        W37Case(
            name="inline_startup_quit",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_empty_view",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[J\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_quit_renders_final",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\rfinal\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=1, spec=W37Spec(content="final")),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="altscreen_kill",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[>4m\x1b[?1049h\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[H\x1b[2Jalt\x1b[>4m\x1b[<1u\x1b[6;1H\x1b[?1049l\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="alt", alt_screen=True)),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="no_input_kitty_flags",
            width=20,
            height=6,
            no_input=True,
            expected="\x1b[?25l\x1b[?2004h\r\x1b[Jk2\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=2, spec=W37Spec(content="k", kb_flags=6)),
                    W37Call(op=0, spec=W37Spec(content="k2", kb_flags=2)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_content_change",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[2Dp!\x1b[2Dlo"
                " world\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l"
            ),
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="help!")),
                    W37Call(op=0, spec=W37Spec(content="hello world")),
                    W37Call(op=0, spec=W37Spec(content="hello world")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_grow_shrink",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\r\x1b[Jone\ntwo\nthree\r\x1b[2A\x1b[Ja\nb\nc\nd\ne\r\x1b[4A\x1b[Jx\ny\r\x1b[A\x1b[J\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=0, spec=W37Spec(content="a\nb\nc\nd\ne")),
                    W37Call(op=0, spec=W37Spec(content="x\ny")),
                    W37Call(op=0),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_taller_than_terminal",
            width=20,
            height=4,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jl4\nl5\nl6\nl7\r\x1b[3A\x1b[Jm4\nm5\nm6\nm7\r\x1b[3A\x1b[Jm4\nm5\nm6\nm7\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="l1\nl2\nl3\nl4\nl5\nl6\nl7")),
                    W37Call(op=0, spec=W37Spec(content="m1\nm2\nm3\nm4\nm5\nm6\nm7")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_line_wider_than_terminal",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jabcdefghijklmnopqrst\rshort\x1b[K\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(
                        op=0, spec=W37Spec(content="abcdefghijklmnopqrstuvwxyz0123")
                    ),
                    W37Call(op=0, spec=W37Spec(content="short")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_last_column",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[J12345678901234567890\r\x1b[19CX\r\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="12345678901234567890")),
                    W37Call(op=0, spec=W37Spec(content="1234567890123456789X")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="inline_wide_chars",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[J\x1b[?7l\x1b[K日本語"
                " ok\x1b[?7h\x1b[10G\x1b[?7l\n\x1b[K👩‍👩‍👧"
                " fam\x1b[?7h\x1b[11G\x1b[?7l\r\x1b[A\x1b[K日本"
                " ok!\x1b[?7h\x1b[9G\x1b[?7l\n\x1b[K👩‍👩‍👧"
                " fam\x1b[?7h\x1b[11G\x1b[?7l\r\x1b[A\x1b[K日本"
                " ok!\x1b[?7h\x1b[9G\x1b[?7l\n\x1b[K👩‍👩‍👧"
                " fam\x1b[?7h\x1b[11G\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l"
            ),
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="日本語 ok\n👩‍👩‍👧 fam")),
                    W37Call(op=0, spec=W37Spec(content="日本 ok!\n👩‍👩‍👧 fam")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="altscreen_toggle",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[>4m\x1b[<1u\x1b[?1049h\x1b[?25l\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[H\x1b[2Jalt\x1b[>4m\x1b[<1u\x1b[?1049l\x1b[?25l\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jback\r\x1b[>4m\x1b[<1u\x1b[?1049h\x1b[?25l\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[H\x1b[2Jalt2\x1b[>4m\x1b[<1u\x1b[6;1H\x1b[?1049l\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="alt", alt_screen=True)),
                    W37Call(op=0, spec=W37Spec(content="back")),
                    W37Call(op=0, spec=W37Spec(content="alt2", alt_screen=True)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="altscreen_start_autoexit",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[>4m\x1b[?1049h\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[H\x1b[2Jalt\nscreen\rSCREEN\x1b[>4m\x1b[<1u\x1b[6;1H\x1b[?1049l\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="alt\nscreen", alt_screen=True)),
                    W37Call(op=0, spec=W37Spec(content="alt\nSCREEN", alt_screen=True)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="mouse_modes",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[?1002h\x1b[?1006h\rcell\x1b[K\x1b[?1002l\x1b[?1003h\x1b[?1006h\rall\x1b[K\x1b[?1003l\x1b[?1002h\x1b[?1006h\rcel2\x1b[?1002l\x1b[?1003l\x1b[?1006l\rnone\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="cell", mouse_mode=1)),
                    W37Call(op=0, spec=W37Spec(content="all", mouse_mode=2)),
                    W37Call(op=0, spec=W37Spec(content="cel2", mouse_mode=1)),
                    W37Call(op=0, spec=W37Spec(content="none")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="mouse_allmotion_quit",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[?1003h\x1b[?1006h\rall\x1b[K\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l\x1b[?1002l\x1b[?1003l\x1b[?1006l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="all", mouse_mode=2)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="focus_toggle",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[?1004h\rf1\x1b[K\x1b[?1004l\rf0\x1b[?1004h\rf2\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l\x1b[?1004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="f1", report_focus=True)),
                    W37Call(op=0, spec=W37Spec(content="f0")),
                    W37Call(op=0, spec=W37Spec(content="f2", report_focus=True)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="bracketed_paste_toggle",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[?2004l\rnobp\x1b[K\x1b[?2004h\rbp\x1b[K\x1b[?2004l\rnobp2\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(
                        op=0, spec=W37Spec(content="nobp", disable_bracketed_paste=True)
                    ),
                    W37Call(op=0, spec=W37Spec(content="bp")),
                    W37Call(
                        op=0,
                        spec=W37Spec(content="nobp2", disable_bracketed_paste=True),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="kitty_flags_in_place",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[>4;2m\x1b[=3;1u\x1b[?u\ret\x1b[K\x1b[>4;2m\x1b[=7;1u\x1b[?u\ralt\x1b[>4;2m\x1b[=15;1u\x1b[?u\x1b[Dl\x1b[>4;2m\x1b[=31;1u\x1b[?u\rassoc\x1b[>4;2m\x1b[=1;1u\x1b[?u\rnone\x1b[K\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="et", kb_flags=2)),
                    W37Call(op=0, spec=W37Spec(content="alt", kb_flags=6)),
                    W37Call(op=0, spec=W37Spec(content="all", kb_flags=14)),
                    W37Call(op=0, spec=W37Spec(content="assoc", kb_flags=30)),
                    W37Call(op=0, spec=W37Spec(content="none")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="kitty_flags_initial",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>31u\x1b[?u\r\x1b[Jkb\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="kb", kb_flags=30)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="kitty_flags_altscreen",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>3u\x1b[?u\r\x1b[Jkb\x1b[>4m\x1b[<1u\x1b[?1049h\x1b[?25l\x1b[>4;2m\x1b[>3u\x1b[?u\x1b[H\x1b[2Jalt\x1b[>4m\x1b[<1u\x1b[?1049l\x1b[?25l\x1b[>4;2m\x1b[>7u\x1b[?u\r\x1b[Jinline\r\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="kb", kb_flags=2)),
                    W37Call(
                        op=0, spec=W37Spec(content="alt", alt_screen=True, kb_flags=2)
                    ),
                    W37Call(op=0, spec=W37Spec(content="inline", kb_flags=6)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="cursor_show_move_hide",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jabcdef\nghijkl\x1b[1"
                " q\r\x1b[A\x1b[?25h\x1b[?25l\n\x1b[3C\x1b[?25h\x1b[?25l\x1b[0"
                " q\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l"
            ),
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="abcdef\nghijkl")),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="abcdef\nghijkl",
                            has_cursor=True,
                            cursor_x=0,
                            cursor_y=0,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="abcdef\nghijkl",
                            has_cursor=True,
                            cursor_x=3,
                            cursor_y=1,
                        ),
                    ),
                    W37Call(op=0, spec=W37Spec(content="abcdef\nghijkl")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="cursor_shapes",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[1"
                " q\r\x1b[Jc\x1b[?25h\x1b[?25l\x1b[2 q\x1b[?25h\x1b[?25l\x1b[3"
                " q\x1b[?25h\x1b[?25l\x1b[4 q\x1b[?25h\x1b[?25l\x1b[5"
                " q\x1b[?25h\x1b[?25l\x1b[6"
                " q\x1b[?25h\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?2004l\x1b[0 q"
            ),
            calls=List[W37Call](
                [
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c", has_cursor=True, cursor_x=1, cursor_y=0
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=1,
                            cursor_y=0,
                            cursor_blink=False,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=1,
                            cursor_y=0,
                            cursor_shape=1,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=1,
                            cursor_y=0,
                            cursor_shape=1,
                            cursor_blink=False,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=1,
                            cursor_y=0,
                            cursor_shape=2,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=1,
                            cursor_y=0,
                            cursor_shape=2,
                            cursor_blink=False,
                        ),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="cursor_color",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[1"
                " q\r\x1b[Jc\r\x1b[?25h\x1b[?25l\x1b]12;#fc618d\x07\x1b[?25h\x1b[?25l\x1b]12;#5ad4e6\x07\x1b[?25h\x1b[?25l\x1b]112\x07\x1b[?25h\x1b[?25l\x1b]12;#ffffff\x07\x1b[?25h\x1b[>4m\x1b[<1u\x1b[J\x1b[?2004l\x1b]112\x07"
            ),
            calls=List[W37Call](
                [
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c", has_cursor=True, cursor_x=0, cursor_y=0
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=0,
                            cursor_y=0,
                            cursor_color=16540045,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=0,
                            cursor_y=0,
                            cursor_color=5952742,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c", has_cursor=True, cursor_x=0, cursor_y=0
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="c",
                            has_cursor=True,
                            cursor_x=0,
                            cursor_y=0,
                            cursor_color=16777215,
                        ),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="cursor_altscreen",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[>4m\x1b[?1049h\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[1"
                " q\x1b[H\x1b[2Jalt\nscreen\x1b[2;3H\x1b[?25h\x1b[?25l\x1b[1;5H\x1b[?25h\x1b[>4m\x1b[<1u\x1b[6;1H\x1b[?1049l\x1b[?2004l"
            ),
            calls=List[W37Call](
                [
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="alt\nscreen",
                            alt_screen=True,
                            has_cursor=True,
                            cursor_x=2,
                            cursor_y=1,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="alt\nscreen",
                            alt_screen=True,
                            has_cursor=True,
                            cursor_x=4,
                            cursor_y=0,
                        ),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="fg_bg_colors",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b]10;#fc618d\x07\rfg\x1b[K\x1b]11;#5ad4e6\x07\rbg\x1b]10;#5ad4e6\x07\x1b]11;#fc618d\x07\rsw\x1b]110\x07\x1b]111\x07\run\x1b]10;#ffffff\x07\x1b]11;#5ad4e6\x07\rend\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l\x1b]111\x07\x1b]110\x07",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="fg", fg_color=16540045)),
                    W37Call(
                        op=0,
                        spec=W37Spec(content="bg", fg_color=16540045, bg_color=5952742),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(content="sw", fg_color=5952742, bg_color=16540045),
                    ),
                    W37Call(op=0, spec=W37Spec(content="un")),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="end", fg_color=16777215, bg_color=5952742
                        ),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="window_title",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b]2;one\x07\rt1\x1b[K\x1b]2;two\x07\rt2\x1b]2;\x07\rt0\x1b]2;three\x07\rt3\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l\x1b]2;\x07",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=0, spec=W37Spec(content="t1", title="one")),
                    W37Call(op=0, spec=W37Spec(content="t2", title="two")),
                    W37Call(op=0, spec=W37Spec(content="t0")),
                    W37Call(op=0, spec=W37Spec(content="t3", title="three")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="window_title_initial_empty",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="progress_bar",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b]9;4;1;10\x07\rd10\x1b[K\x1b]9;4;1;50\x07\rd50\x1b]9;4;2;70\x07\re\x1b[K\x1b]9;4;3\x07\ri\x1b]9;4;4;100\x07\rw\x1b]9;4;0\x07\rn\x1b]9;4;0\x07il\x1b]9;4;1;0\x07\rq\x1b[K\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l\x1b]9;4;0\x07",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="d10",
                            has_progress=True,
                            progress_state=1,
                            progress_value=10,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="d50",
                            has_progress=True,
                            progress_state=1,
                            progress_value=50,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="e",
                            has_progress=True,
                            progress_state=2,
                            progress_value=70,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="i",
                            has_progress=True,
                            progress_state=3,
                            progress_value=0,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="w",
                            has_progress=True,
                            progress_state=4,
                            progress_value=150,
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="n",
                            has_progress=True,
                            progress_state=0,
                            progress_value=0,
                        ),
                    ),
                    W37Call(op=0, spec=W37Spec(content="nil")),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="q",
                            has_progress=True,
                            progress_state=1,
                            progress_value=-5,
                        ),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="program_status",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b]7501;state=working:progress=10:app=gen:title=QnVpbGQ=\x07\rs1\x1b[K\x1b]7501;state=working:progress=60:app=gen:title=QnVpbGQ=\x07\rs2\x1b]7501;state=clear\x07\x1b]7501;state=blocked:id=job/1:kind=question:app=gen:msg=Q29udGludWU/\x07\rs3\x1b]7501;state=clear:id=job/1\x07\rs4\x1b]7501;state=done:app=gen\x07\rs5\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="s1",
                            has_status=True,
                            status_state="working",
                            status_app="gen",
                            status_progress=10,
                            status_has_progress=True,
                            status_title="Build",
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="s2",
                            has_status=True,
                            status_state="working",
                            status_app="gen",
                            status_progress=60,
                            status_has_progress=True,
                            status_title="Build",
                        ),
                    ),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="s3",
                            has_status=True,
                            status_state="blocked",
                            status_id="job/1",
                            status_app="gen",
                            status_kind="question",
                            status_message="Continue?",
                        ),
                    ),
                    W37Call(op=0, spec=W37Spec(content="s4")),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="s5",
                            has_status=True,
                            status_state="done",
                            status_app="gen",
                        ),
                    ),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="sync_output_enabled",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[1"
                " q\r\x1b[Ja\x1b[?25h\x1b[?2026hb\x1b[?2026l\x1b[?2026h\x1b[?25l\x1b[0"
                " qc\x1b[?2026l\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l"
            ),
            calls=List[W37Call](
                [
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="a", has_cursor=True, cursor_x=1, cursor_y=0
                        ),
                    ),
                    W37Call(op=5, a=1),
                    W37Call(
                        op=0,
                        spec=W37Spec(
                            content="ab", has_cursor=True, cursor_x=2, cursor_y=0
                        ),
                    ),
                    W37Call(op=0, spec=W37Spec(content="abc")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="unicode_core_enabled",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[J\x1b[?7l\x1b[K👩‍👩‍👧"
                " x\x1b[?7h\x1b[9G\x1b[?2027h\x1b[?7l\r\x1b[K👩‍👩‍👧"
                " y\x1b[?7h\x1b[5G\x1b[?7l\r\x1b[K👩‍👩‍👧"
                " y\x1b[?7h\x1b[5G\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l\x1b[?2027l"
            ),
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="👩‍👩‍👧 x")),
                    W37Call(op=6, a=1),
                    W37Call(op=0, spec=W37Spec(content="👩‍👩‍👧 y")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="resize_inline",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jone\ntwo\nthree\r\x1b[2A\x1b[Jone\ntwo\nthree\r\x1b[2A\x1b[Jone\ntwo\nthree\r\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=4, a=30, b=6),
                    W37Call(op=0, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=4, a=10, b=4),
                    W37Call(op=0, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="resize_altscreen",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[>4m\x1b[?1049h\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[H\x1b[2Jalt\nscreen\x1b[H\x1b[2Jalt\nscreen\x1b[>4m\x1b[<1u\x1b[3;1H\x1b[?1049l\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="alt\nscreen", alt_screen=True)),
                    W37Call(op=4, a=12, b=3),
                    W37Call(op=0, spec=W37Spec(content="alt\nscreen", alt_screen=True)),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="println_basic",
            width=20,
            height=6,
            no_input=False,
            expected=(
                "\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\r\n\x1b[A\x1b[L\x1b[Kline"
                " one\r\n\r\n\x1b[A\x1b[L\x1b[Kn=2\r\n\r\n\n\x1b[2A\x1b[2L\x1b[Ka\r\n\x1b[Kb\r\n\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l"
            ),
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=7, s1="line one"),
                    W37Call(op=7, s1="n=2"),
                    W37Call(op=7, s1="a\nb"),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="println_multiline_view",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jone\ntwo\nthree\r\n\x1b[3A\x1b[L\x1b[Kabove\r\n\x1b[>4m\x1b[<1u\n\n\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=7, s1="above"),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="println_empty_noop",
            width=20,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=7),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="println_before_first_flush",
            width=20,
            height=6,
            no_input=False,
            expected="\r\x1b[2B\n\x1b[3A\x1b[L\x1b[Kearly\r\n\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\x1b[Jone\ntwo\nthree\x1b[>4m\x1b[<1u\r\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=2, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=7, s1="early"),
                    W37Call(op=0, spec=W37Spec(content="one\ntwo\nthree")),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="println_wrap_boundaries",
            width=10,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jhello\r\n\x1b[A\x1b[L\x1b[K0123456789\r\n\r\n\n\x1b[2A\x1b[2L\x1b[K0123456789A\r\n\r\n\n\n\x1b[3A\x1b[3L\x1b[K0123456789012345678901234\r\n\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="hello")),
                    W37Call(op=7, s1="0123456789"),
                    W37Call(op=7, s1="0123456789A"),
                    W37Call(op=7, s1="0123456789012345678901234"),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )

    cases.append(
        W37Case(
            name="println_width_wcwidth",
            width=4,
            height=6,
            no_input=False,
            expected="\x1b[?25l\x1b[?2004h\x1b[>4;2m\x1b[>1u\x1b[?u\r\x1b[Jv\r\n\n\x1b[2A\x1b[2L\x1b[K👩‍👩‍👧\r\n\x1b[>4m\x1b[<1u\x1b[J\x1b[?25h\x1b[?2004l",
            calls=List[W37Call](
                [
                    W37Call(op=0, spec=W37Spec(content="v")),
                    W37Call(op=7, s1="👩‍👩‍👧"),
                    W37Call(op=8),
                    W37Call(op=3),
                ]
            ),
        )
    )
    return cases^
