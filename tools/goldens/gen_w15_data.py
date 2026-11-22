#!/usr/bin/env python3
"""Generate tests/w15_*_data.mojo from the committed ultraviolet goldens.

Task W1.5 (mouse, paste, focus, colour-scheme events; 00 §4.7-§4.8).
Source of truth (decision D16):
  tests/goldens/ultraviolet/decode/mouse_sgr.json       TERM-070/071/072/077
  tests/goldens/ultraviolet/decode/mouse_x10.json       TERM-073/071
  tests/goldens/ultraviolet/decode/csi_tilde_keys.json  TERM-081 (paste rows)
  tests/goldens/ultraviolet/decode/replies.json         TERM-083/084 rows
  tests/goldens/ultraviolet/encode/mode_encoders.json   TERM-074/075/082
  tests/goldens/ultraviolet/events/event_methods.json   TERM-077 rows
  tests/goldens/ultraviolet/keys/mouse_pixel_to_cell.json TERM-076
  tests/goldens/ultraviolet/keys/mouse_string.json      TERM-077
  tests/goldens/ultraviolet/scan/bracketed_paste.json   TERM-078..081

Only the cases W1.5 owns are converted: the other rows of the shared
files (csi_tilde key rows, replies rows, mode encoder rows) belong to
W1.3/W1.4/W1.6 and are converted by their own generators.

Run: python3 tools/goldens/gen_w15_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet")

# Event kind values (tui.term.decoder). Kept in sync by hand; the numbers
# are stable because the decoder module documents them.
KIND = {
    "KeyPress": 1,
    "KeyRelease": 2,
    "MouseClick": 3,
    "MouseRelease": 4,
    "MouseWheel": 5,
    "MouseMotion": 6,
    "PasteStart": 7,
    "PasteEnd": 8,
    "Paste": 9,
    "Focus": 10,
    "Blur": 11,
    "DarkColorScheme": 12,
    "LightColorScheme": 13,
    "Unknown": 15,  # kind-specific unknowns resolved below
}
UNKNOWN_KIND = {
    "raw": 15,
    "csi": 16,
    "ss3": 17,
    "osc": 18,
    "dcs": 19,
    "apc": 20,
    "sos": 21,
    "pm": 22,
}


def load(rel):
    with open(os.path.join(GOLD, rel)) as f:
        return json.load(f)


def moj_str(s):
    """Escape a Python str as a Mojo double-quoted string literal.

    Control codepoints (< 0x20, 0x7f) become \\xHH (single bytes, matching
    the UTF-8 encoding of those codepoints); everything else passes through
    as raw UTF-8, which Mojo source files are.
    """
    out = []
    for ch in s:
        cp = ord(ch)
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif cp < 0x20 or cp == 0x7F:
            out.append("\\x%02x" % cp)
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def event_kind(ev):
    if ev["type"] == "Unknown":
        return UNKNOWN_KIND.get(ev.get("kind", "raw"), 15)
    return KIND[ev["type"]]


def mods_csv(ev):
    return ",".join(ev.get("mods", []))


def hex_of(ev):
    b = ev.get("bytes")
    return b["hex"] if b else ""


def emit_struct(name, fields, doc=""):
    lines = []
    if doc:
        lines.append(f"# {doc}")
    lines.append(f"struct {name}(Copyable, Movable):")
    lines.append("    var " + "\n    var ".join(f"{fn}: {ft}" for fn, ft in fields))
    sig = ", ".join(
        f"var {fn}: {ft}" if ft.startswith("List") else f"{fn}: {ft}"
        for fn, ft in fields
    )
    lines.append("")
    lines.append(f"    def __init__(out self, {sig}):")
    for fn, ft in fields:
        if ft.startswith("List"):
            lines.append(f"        self.{fn} = {fn}^")
        else:
            lines.append(f"        self.{fn} = {fn}")
    return "\n".join(lines)


def emit_list(var, item, rows):
    lines = [f"def {var}() -> List[{item}]:"]
    lines.append(f"    var out = List[{item}](capacity={len(rows)})")
    for r in rows:
        lines.append(f"    out.append({item}({', '.join(r)}))")
    lines.append("    return out^")
    lines.append("")
    return "\n".join(lines)


def decode_step_row(step):
    ev = step.get("event") or {}
    kind = event_kind(ev) if ev else 0
    has_str = "string" in ev
    return [
        str(step.get("n", 0)),
        str(kind),
        str(ev.get("x", 0)),
        str(ev.get("y", 0)),
        str(ev.get("button", 0)),
        str(ev.get("mod", 0)),
        moj_str(mods_csv(ev)),
        str(ev.get("code", 0)),
        moj_str(ev.get("text", "") if ev else ""),
        ("True" if has_str else "False"),
        moj_str(ev.get("string", "") if has_str else ""),
        moj_str(hex_of(ev)),
    ]


def gen_decoder_data():
    sgr = load("decode/mouse_sgr.json")["cases"]
    x10 = load("decode/mouse_x10.json")["cases"]
    tilde = [
        c
        for c in load("decode/csi_tilde_keys.json")["cases"]
        if c["input"]["hex"] in ("1b5b3230307e", "1b5b3230317e")
    ]
    replies = [
        c
        for c in load("decode/replies.json")["cases"]
        if c["input"]["hex"]
        in ("1b5b49", "1b5b4f", "1b5b3f3939373b316e", "1b5b3f3939373b326e", "1b5b3f3939373b336e")
    ]

    def steps_lit(case):
        parts = []
        for st in case["decode"]:
            parts.append("W15DecodeStep(" + ", ".join(decode_step_row(st)) + ")")
        return "[" + ", ".join(parts) + "]"

    def cases(rows):
        out = []
        for i, c in enumerate(rows):
            out.append(
                [
                    moj_str(f"case {i + 1}: {c['input']['repr']}"),
                    moj_str(c["input"]["hex"]),
                    steps_lit(c),
                ]
            )
        return out

    parts = []
    parts.append(
        '"""GENERATED FILE — do not edit by hand.\n\n'
        "Golden decode cases for tests/test_w15_decoder.mojo (task W1.5,\n"
        "00 §4.7-§4.8). Source of truth (D16):\n"
        "tests/goldens/ultraviolet/decode/mouse_sgr.json (TERM-070/071/072),\n"
        "decode/mouse_x10.json (TERM-073/071), the paste-marker rows of\n"
        "decode/csi_tilde_keys.json (TERM-081) and the focus/blur/colour-scheme\n"
        "rows of decode/replies.json (TERM-083/084).\n"
        "Regenerate with: python3 tools/goldens/gen_w15_data.py\n\n"
        'Input bytes travel as hex (Mojo string literals cannot hold the\n'
        "non-UTF-8 X10 coordinate bytes); `hex_bytes` decodes them.\n"
        '"""'
    )
    parts.append("from std.collections import List\n")
    parts.append(emit_struct("W15DecodeStep", [
        ("n", "Int"),
        ("kind", "Int"),
        ("x", "Int"),
        ("y", "Int"),
        ("button", "Int"),
        ("mod", "Int"),
        ("mods_csv", "String"),
        ("code", "Int"),
        ("text", "String"),
        ("has_str", "Bool"),
        ("str_out", "String"),
        ("data_hex", "String"),
    ]))
    parts.append("")

    # step-list builder used by the case rows above.
    parts.append(emit_struct("W15DecodeCase", [
        ("name", "String"),
        ("input_hex", "String"),
        ("steps", "List[W15DecodeStep]"),
    ]))
    parts.append("")
    parts.append(emit_list("w15_sgr_cases", "W15DecodeCase", cases(sgr)))
    parts.append(emit_list("w15_x10_cases", "W15DecodeCase", cases(x10)))
    parts.append(emit_list("w15_paste_marker_cases", "W15DecodeCase", cases(tilde)))
    parts.append(emit_list("w15_focus_scheme_cases", "W15DecodeCase", cases(replies)))
    hex_bytes_fn = (
        "def _hex_val(c: Int) -> Int:\n"
        '    """Hex digit value (the goldens are lowercase; accept both)."""\n'
        "    if c >= 48 and c <= 57:\n"
        "        return c - 48\n"
        "    if c >= 97 and c <= 102:\n"
        "        return c - 97 + 10\n"
        "    if c >= 65 and c <= 70:\n"
        "        return c - 65 + 10\n"
        "    return 0\n"
        "\n"
        "\n"
        "def hex_bytes(hex_str: String) -> List[UInt8]:\n"
        '    """Decode a hex string (the goldens\' canonical byte form) into\n'
        "    a byte list. Mojo string literals cannot hold invalid UTF-8, so\n"
        '    every golden input travels as hex."""\n'
        "    var digits = List[Int](capacity=hex_str.byte_length())\n"
        "    for b in hex_str.bytes():\n"
        "        digits.append(_hex_val(Int(b)))\n"
        "    var out = List[UInt8](capacity=len(digits) // 2)\n"
        "    var i = 0\n"
        "    while i + 1 < len(digits):\n"
        "        out.append(UInt8(digits[i] * 16 + digits[i + 1]))\n"
        "        i += 2\n"
        "    return out^"
    )
    parts.append(hex_bytes_fn)
    path = os.path.join(ROOT, "tests", "w15_decoder_data.mojo")
    with open(path, "w") as f:
        f.write("\n\n".join(parts) + "\n")
    print("wrote", path)


def gen_mouse_data():
    ms = load("keys/mouse_string.json")["cases"]
    px = load("keys/mouse_pixel_to_cell.json")["cases"]
    enc = load("encode/mode_encoders.json")["cases"]
    em = load("events/event_methods.json")["cases"]

    button_rows = []
    for c in ms:
        button_rows.append(
            [
                str(c["button"]),
                moj_str(c["button_string"]),
                f"[{', '.join(moj_str(s) for s in c['strings'])}]",
            ]
        )

    pixel_rows = []
    for c in px:
        pixel_rows.append(
            [
                str(c["in"]["x"]),
                str(c["in"]["y"]),
                str(c["winsize"]["col"]),
                str(c["winsize"]["row"]),
                str(c["winsize"]["xpixel"]),
                str(c["winsize"]["ypixel"]),
                str(c["out"]["x"]),
                str(c["out"]["y"]),
                str(c["out"]["button"]),
                str(c["out"]["mod"]),
            ]
        )

    def enc_rows(prefix):
        out = []
        for c in enc:
            if c["name"].startswith(prefix):
                out.append([moj_str(c["name"]), moj_str(c["result"]["out"])])
        return out

    paste_rows = enc_rows("EncodeBracketedPaste")
    mode_rows = enc_rows("EncodeMouseMode")
    encoding_rows = enc_rows("EncodeMouseEncoding")

    em_rows = []
    for c in em:
        ev = c["event"]
        if ev.get("type") in (
            "MouseClick",
            "MouseRelease",
            "MouseWheel",
            "MouseMotion",
            "Paste",
        ):
            em_rows.append(
                [
                    moj_str(c["name"]),
                    str(event_kind(ev)),
                    str(ev.get("x", 0)),
                    str(ev.get("y", 0)),
                    str(ev.get("button", 0)),
                    str(ev.get("mod", 0)),
                    moj_str(ev.get("content", "")),
                    moj_str(c.get("string") or ""),
                ]
            )

    parts = []
    parts.append(
        '"""GENERATED FILE — do not edit by hand.\n\n'
        "Golden cases for tests/test_w15_mouse.mojo (task W1.5, 00 §4.7).\n"
        "Source of truth (D16): keys/mouse_string.json (TERM-077),\n"
        "keys/mouse_pixel_to_cell.json (TERM-076), the mouse-mode/encoding\n"
        "and bracketed-paste rows of encode/mode_encoders.json\n"
        "(TERM-074/075/082), and the mouse/paste rows of\n"
        "events/event_methods.json (TERM-077).\n"
        "Regenerate with: python3 tools/goldens/gen_w15_data.py\n"
        '"""'
    )
    parts.append("from std.collections import List\n")
    parts.append(emit_struct("W15ButtonStringCase", [
        ("button", "Int"),
        ("button_string", "String"),
        ("strings", "List[String]"),
    ]))
    parts.append("")
    parts.append(emit_list("w15_button_string_cases", "W15ButtonStringCase", button_rows))
    parts.append(
        "def w15_mods() -> List[Int]:\n"
        '    """The 14 modifier sets the keystroke/mouse goldens sweep\n'
        '    (shift, alt, ctrl, meta, hyper, super, the three locks,\n'
        '    ctrl|alt, ctrl|shift, all six, all six + caps + num)."""\n'
        "    var out = List[Int](capacity=14)\n"
        "    for v in [0, 1, 2, 4, 8, 16, 32, 64, 128, 256, 6, 5, 63, 191]:\n"
        "        out.append(v)\n"
        "    return out^"
    )
    parts.append("")
    parts.append(emit_struct("W15PixelCase", [
        ("in_x", "Int"),
        ("in_y", "Int"),
        ("col", "Int"),
        ("row", "Int"),
        ("xpixel", "Int"),
        ("ypixel", "Int"),
        ("out_x", "Int"),
        ("out_y", "Int"),
        ("out_button", "Int"),
        ("out_mod", "Int"),
    ]))
    parts.append("")
    parts.append(emit_list("w15_pixel_cases", "W15PixelCase", pixel_rows))
    parts.append("")
    parts.append(emit_struct("W15EncodeCase", [("name", "String"), ("out_str", "String")]))
    parts.append("")
    parts.append(emit_list("w15_paste_encode_cases", "W15EncodeCase", paste_rows))
    parts.append(emit_list("w15_mouse_mode_cases", "W15EncodeCase", mode_rows))
    parts.append(emit_list("w15_mouse_encoding_cases", "W15EncodeCase", encoding_rows))
    parts.append("")
    parts.append(emit_struct("W15EventStringCase", [
        ("name", "String"),
        ("kind", "Int"),
        ("x", "Int"),
        ("y", "Int"),
        ("button", "Int"),
        ("mod", "Int"),
        ("text", "String"),
        ("str_out", "String"),
    ]))
    parts.append("")
    parts.append(emit_list("w15_event_string_cases", "W15EventStringCase", em_rows))
    path = os.path.join(ROOT, "tests", "w15_mouse_data.mojo")
    with open(path, "w") as f:
        f.write("\n\n".join(parts) + "\n")
    print("wrote", path)


def scan_event_row(ev):
    # The scan golden carries `string` on key events and `content` on
    # Paste events (whose String() is the content); marker/focus events
    # have neither.
    str_out = ev.get("string", "")
    if ev.get("type") == "Paste":
        str_out = ev.get("content", "")
    return [
        str(event_kind(ev)),
        str(ev.get("x", 0)),
        str(ev.get("y", 0)),
        str(ev.get("button", 0)),
        str(ev.get("mod", 0)),
        str(ev.get("code", 0)),
        moj_str(ev.get("text", "") or ev.get("content", "") or ""),
        moj_str(str_out),
    ]


def gen_scanner_data():
    sc = load("scan/bracketed_paste.json")["cases"]
    case_rows = []
    for c in sc:
        step_rows = []
        for st in c["steps"]:
            op = {"feed": 0, "timeout": 1, "eof": 2}[st["op"]]
            evs = ", ".join(
                "W15ScanEvent(" + ", ".join(scan_event_row(e)) + ")"
                for e in st["events"]
            )
            step_rows.append(
                "W15ScanStep("
                + str(op)
                + ", "
                + moj_str(st.get("bytes", {}).get("hex", ""))
                + ", "
                + str(st.get("n", 0))
                + ", ["
                + evs
                + "], "
                + moj_str(st.get("buffered", {}).get("hex", ""))
                + ")"
            )
        case_rows.append(
            [
                moj_str(c["name"]),
                "[" + ", ".join(step_rows) + "]",
            ]
        )

    parts = []
    parts.append(
        '"""GENERATED FILE — do not edit by hand.\n\n'
        "Golden scanner cases for tests/test_w15_scanner.mojo (task W1.5,\n"
        "00 §4.8). Source of truth (D16):\n"
        "tests/goldens/ultraviolet/scan/bracketed_paste.json\n"
        "(TERM-078/079/080/081) — every case, byte-exact.\n"
        "Regenerate with: python3 tools/goldens/gen_w15_data.py\n\n"
        'Feed/flush bytes travel as hex (some inputs are not valid UTF-8);\n'
        'decoded by `hex_bytes` from tests/w15_decoder_data.mojo. Ops:\n'
        '0 feed (scan with expired=false), 1 timeout, 2 eof (both scan with\n'
        'expired=true).\n'
        '"""'
    )
    parts.append("from std.collections import List\n")
    parts.append(emit_struct("W15ScanEvent", [
        ("kind", "Int"),
        ("x", "Int"),
        ("y", "Int"),
        ("button", "Int"),
        ("mod", "Int"),
        ("code", "Int"),
        ("text", "String"),
        ("str_out", "String"),
    ]))
    parts.append("")
    parts.append(emit_struct("W15ScanStep", [
        ("op", "Int"),
        ("bytes_hex", "String"),
        ("n", "Int"),
        ("events", "List[W15ScanEvent]"),
        ("buffered_hex", "String"),
    ]))
    parts.append("")
    parts.append(emit_struct("W15ScanCase", [
        ("name", "String"),
        ("steps", "List[W15ScanStep]"),
    ]))
    parts.append("")
    parts.append(emit_list("w15_scan_cases", "W15ScanCase", case_rows))
    path = os.path.join(ROOT, "tests", "w15_scanner_data.mojo")
    with open(path, "w") as f:
        f.write("\n\n".join(parts) + "\n")
    print("wrote", path)


if __name__ == "__main__":
    gen_decoder_data()
    gen_mouse_data()
    gen_scanner_data()
