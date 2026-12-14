#!/usr/bin/env python3
"""Generate tests/w07_mode_encoder_data.mojo from the committed ultraviolet
goldens (task W1.7, decision D16).

Source of truth: tests/goldens/ultraviolet/encode/mode_encoders.json —
byte-exact expected output generated from the pinned Go libraries. This
script selects the W1.7 cases (TERM-101..TERM-105: cursor shape, default
colours, window title, progress bar, program status) and re-emits them as a
Mojo data module. The input tables mirror the Go generator
(tests/goldens/gen/cmd/ultraviolet/screen.go, genEncoders) so each expected
byte string keeps its original input.

Regenerate with: python3 tools/encoders/gen_w07_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GOLDEN = ROOT / "tests/goldens/ultraviolet/encode/mode_encoders.json"
OUT = ROOT / "tests/w07_mode_encoder_data.mojo"

SHAPES = {"block": 0, "underline": 1, "bar": 2}
PROGRESS_STATES = {
    "None": 0,
    "Default": 1,
    "Error": 2,
    "Indeterminate": 3,
    "Warning": 4,
}
# Go generator input table (genEncoders), keyed by the golden case suffix.
# kind: 0 = RGB (straight components), 1 = Ansi16(index), 2 = Ansi256(index),
# 3 = NoColor. Go's "rgba translucent" input is alpha-premultiplied
# color.RGBA{0x10,0x20,0x30,0x80}; the port stores straight RGB, so the
# equivalent input is the un-premultiplied RGB(0x20,0x40,0x60) (the encoder
# must emit the same #204060 bytes either way).
COLOR_INPUTS = {
    "rgb": (0, 0x22, 0x22, 0x22),
    "ansi red": (1, 1, 0, 0),
    "indexed 208": (2, 208, 0, 0),
    "nil (reset)": (3, 0, 0, 0),
    "rgba translucent": (0, 0x20, 0x40, 0x60),
}
TITLES = ["hello", "", "with\x07bel", "日本"]
STATUS_INPUTS = {
    "nil": None,  # no-arg overload: clear every record
    "idle": ("idle", "", "", "", 0, False, "", ""),
    "working": ("working", "", "demo", "", 40, True, "Build", "compiling"),
    "blocked": ("blocked", "job/1", "", "question", 0, False, "", ""),
    "done": ("done", "", "", "", 0, False, "", ""),
    "error": ("error", "", "", "", 0, False, "", "boom; with=chars"),
    "clear": ("clear", "job/1", "", "", 0, False, "", ""),
    "bogus": ("bogus", "", "", "", 0, False, "", ""),
}


def mojo_escape(s: str) -> str:
    out = []
    for b in s.encode("utf-8"):
        if b == 0x5C:
            out.append("\\\\")
        elif b == 0x22:
            out.append('\\"')
        elif b == 0x0A:
            out.append("\\n")
        elif b == 0x0D:
            out.append("\\r")
        elif b == 0x09:
            out.append("\\t")
        elif 0x20 <= b <= 0x7E:
            out.append(chr(b))
        else:
            out.append(f"\\x{b:02x}")
    return '"{}"'.format("".join(out))


def mstr(s: str) -> str:
    return mojo_escape(s)


def mint(v) -> str:
    return str(int(v))


def mbool(v) -> str:
    return "True" if v else "False"


def main() -> None:
    data = json.loads(GOLDEN.read_text(encoding="utf-8"))
    cases = data["cases"]

    cursor = []
    colors: dict[str, dict] = {}
    titles = []
    progress = []
    status = []

    for case in cases:
        name = case["name"]
        result = case["result"]
        if name.startswith("CursorShape.Encode "):
            rest = name[len("CursorShape.Encode ") :]
            shape_name, blink_s = rest.rsplit(" blink=", 1)
            cursor.append(
                {
                    "name": name,
                    "shape": SHAPES[shape_name],
                    "blink": blink_s == "true",
                    "param": result["param"],
                    "out": result["encode_cursor_style"]["out"],
                },
            )
        elif name.startswith(
            ("EncodeBackgroundColor ", "EncodeForegroundColor ", "EncodeCursorColor "),
        ):
            for prefix, target in (
                ("EncodeBackgroundColor ", "bg"),
                ("EncodeForegroundColor ", "fg"),
                ("EncodeCursorColor ", "cur"),
            ):
                if name.startswith(prefix):
                    input_name = name[len(prefix) :]
                    entry = colors.setdefault(
                        input_name,
                        {"name": input_name, "bg": "", "fg": "", "cur": ""},
                    )
                    entry[target] = result["out"]
        elif name.startswith("EncodeWindowTitle "):
            titles.append({"title": TITLES[len(titles)], "out": result["out"]})
        elif name.startswith("EncodeProgressBar "):
            rest = name[len("EncodeProgressBar ") :]
            if rest == "nil":
                progress.append(
                    {"state": -1, "value": 0, "clamped": 0, "out": result["out"]},
                )
            else:
                state_name, value_s = rest.rsplit(" ", 1)
                progress.append(
                    {
                        "state": PROGRESS_STATES[state_name],
                        "value": int(value_s),
                        "clamped": result["clamped_value"],
                        "out": result["out"]["out"],
                    },
                )
        elif name.startswith("EncodeProgramStatus "):
            rest = name[len("EncodeProgramStatus ") :]
            inputs = STATUS_INPUTS[rest]
            error = result.get("error", "")
            if inputs is None:
                status.append(
                    {
                        "name": "nil",
                        "state": "",
                        "id": "",
                        "app": "",
                        "kind": "",
                        "progress": 0,
                        "has_progress": False,
                        "title": "",
                        "message": "",
                        "out": result["out"],
                        "error": error,
                    },
                )
            else:
                state, sid, app, kind, prog, has_prog, title, message = inputs
                status.append(
                    {
                        "name": rest,
                        "state": state,
                        "id": sid,
                        "app": app,
                        "kind": kind,
                        "progress": prog,
                        "has_progress": has_prog,
                        "title": title,
                        "message": message,
                        "out": result["out"],
                        "error": error,
                    },
                )

    # sanity checks against the Go generator's tables
    assert len(cursor) == 6, cursor
    assert len(colors) == 5, colors
    assert len(titles) == 4, titles
    assert len(progress) == 26, progress
    assert len(status) == 8, status

    lines = []
    w = lines.append
    w('"""GENERATED FILE — do not edit by hand.')
    w("")
    w("Golden cases for tests/test_w07_mode_encoders.mojo (task W1.7, D16).")
    w("Source of truth: tests/goldens/ultraviolet/encode/mode_encoders.json")
    w("(TERM-101..TERM-105 cases only; the bracketed-paste, mouse and kitty")
    w("keyboard cases in the same golden belong to W1.4-W1.6). Inputs mirror")
    w("the Go generator tests/goldens/gen/cmd/ultraviolet/screen.go.")
    w("Regenerate with: python3 tools/encoders/gen_w07_data.py")
    w('"""')
    w("")
    w("from std.collections import List")
    w("")
    w("")
    w("struct CursorCase:")
    w("    var name: String")
    w("    var shape: Int")
    w("    var blink: Bool")
    w("    var param: Int")
    w("    var out: String")
    w("")
    w(
        "    def __init__(out self, name: String, shape: Int, blink: Bool, param: Int, expected: String):",
    )
    w("        self.name = name")
    w("        self.shape = shape")
    w("        self.blink = blink")
    w("        self.param = param")
    w("        self.out = expected")
    w("")
    w("")
    w("struct ColorCase:")
    w("    var name: String")
    w("    var kind: Int  # 0 RGB(a,b,c), 1 Ansi16(a), 2 Ansi256(a), 3 NoColor")
    w("    var a: Int")
    w("    var b: Int")
    w("    var c: Int")
    w("    var bg_out: String")
    w("    var fg_out: String")
    w("    var cur_out: String")
    w("")
    w(
        "    def __init__(out self, name: String, kind: Int, a: Int, b: Int, c: Int, bg: String, fg: String, cur: String):",
    )
    w("        self.name = name")
    w("        self.kind = kind")
    w("        self.a = a")
    w("        self.b = b")
    w("        self.c = c")
    w("        self.bg_out = bg")
    w("        self.fg_out = fg")
    w("        self.cur_out = cur")
    w("")
    w("")
    w("struct TitleCase:")
    w("    var title: String")
    w("    var out: String")
    w("")
    w("    def __init__(out self, title: String, expected: String):")
    w("        self.title = title")
    w("        self.out = expected")
    w("")
    w("")
    w("struct ProgressCase:")
    w("    var state: Int  # -1 = nil bar (no-arg reset overload)")
    w("    var value: Int")
    w("    var clamped: Int")
    w("    var out: String")
    w("")
    w(
        "    def __init__(out self, state: Int, value: Int, clamped: Int, expected: String):",
    )
    w("        self.state = state")
    w("        self.value = value")
    w("        self.clamped = clamped")
    w("        self.out = expected")
    w("")
    w("")
    w("struct StatusCase:")
    w("    var name: String")
    w("    var state: String")
    w("    var id: String")
    w("    var app: String")
    w("    var kind: String")
    w("    var progress: Int")
    w("    var has_progress: Bool")
    w("    var title: String")
    w("    var message: String")
    w("    var out: String")
    w("    var error: String  # non-empty: encode must raise with this message")
    w("")
    w(
        "    def __init__(out self, name: String, state: String, id: String, app: String, kind: String, progress: Int, has_progress: Bool, title: String, message: String, expected: String, error: String):",
    )
    w("        self.name = name")
    w("        self.state = state")
    w("        self.id = id")
    w("        self.app = app")
    w("        self.kind = kind")
    w("        self.progress = progress")
    w("        self.has_progress = has_progress")
    w("        self.title = title")
    w("        self.message = message")
    w("        self.out = expected")
    w("        self.error = error")
    w("")
    w("")
    w("def cursor_cases() -> List[CursorCase]:")
    w("    # %d entries" % len(cursor))
    w("    var cases = List[CursorCase](capacity=%d)" % len(cursor))
    for c in cursor:
        w(
            "    cases.append(CursorCase({}, {}, {}, {}, {}))".format(
                mstr(c["name"]),
                mint(c["shape"]),
                mbool(c["blink"]),
                mint(c["param"]),
                mstr(c["out"]),
            ),
        )
    w("    return cases^")
    w("")
    w("")
    w("def color_cases() -> List[ColorCase]:")
    w("    # %d entries" % len(colors))
    w("    var cases = List[ColorCase](capacity=%d)" % len(colors))
    for name, entry in colors.items():
        kind, a, b, cc = COLOR_INPUTS[name]
        w(
            "    cases.append(ColorCase({}, {}, {}, {}, {}, {}, {}, {}))".format(
                mstr(name),
                mint(kind),
                mint(a),
                mint(b),
                mint(cc),
                mstr(entry["bg"]),
                mstr(entry["fg"]),
                mstr(entry["cur"]),
            ),
        )
    w("    return cases^")
    w("")
    w("")
    w("def title_cases() -> List[TitleCase]:")
    w("    # %d entries" % len(titles))
    w("    var cases = List[TitleCase](capacity=%d)" % len(titles))
    for t in titles:
        w(
            "    cases.append(TitleCase({}, {}))".format(
                mstr(t["title"]),
                mstr(t["out"]),
            ),
        )
    w("    return cases^")
    w("")
    w("")
    w("def progress_cases() -> List[ProgressCase]:")
    w("    # %d entries" % len(progress))
    w("    var cases = List[ProgressCase](capacity=%d)" % len(progress))
    for p in progress:
        w(
            "    cases.append(ProgressCase({}, {}, {}, {}))".format(
                mint(p["state"]),
                mint(p["value"]),
                mint(p["clamped"]),
                mstr(p["out"]),
            ),
        )
    w("    return cases^")
    w("")
    w("")
    w("def status_cases() -> List[StatusCase]:")
    w("    # %d entries" % len(status))
    w("    var cases = List[StatusCase](capacity=%d)" % len(status))
    for s in status:
        w(
            "    cases.append(StatusCase({}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}))".format(
                mstr(s["name"]),
                mstr(s["state"]),
                mstr(s["id"]),
                mstr(s["app"]),
                mstr(s["kind"]),
                mint(s["progress"]),
                mbool(s["has_progress"]),
                mstr(s["title"]),
                mstr(s["message"]),
                mstr(s["out"]),
                mstr(s["error"]),
            ),
        )
    w("    return cases^")

    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("wrote %s (%d lines)" % (OUT, len(lines)))


if __name__ == "__main__":
    main()
