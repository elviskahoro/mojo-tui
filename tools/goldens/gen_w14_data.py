#!/usr/bin/env python3
"""Generate the W1.4 golden data module for tui (task W1.4, 00 §4.6).

Reads the ultraviolet goldens checked in under tests/goldens/ultraviolet/
(generated upstream from the pinned Go sources; see tests/goldens/README.md)
and emits tests/w14_kitty_data.mojo: one plain-Mojo data module the W1.4
test file asserts against, field for field and byte for byte.

Consumed goldens (requirement IDs in MANIFEST.tsv):
  decode/kitty_keyboard.json          TERM-059..TERM-065
  decode/csi_tilde_keys.json          TERM-064 (the kitty event-type rows)
  events/keyboard_enhancements.json   TERM-065, TERM-066
  events/event_methods.json           TERM-068 (the key press/release rows)
  keys/keystroke_codes.json           TERM-068
  keys/string_and_keystroke.json      TERM-068
  keys/match_string.json              TERM-069
  encode/mode_encoders.json           TERM-067 (the kitty keyboard rows)

The rest of decode/csi_tilde_keys.json (TERM-050/TERM-051/TERM-081) and the
scanner-side goldens belong to W1.3/W1.5 and are not consumed here; no
goldens are missing for TERM-059..TERM-069 and none were faked.

Usage: python3 tools/goldens/gen_w14_data.py
"""

import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet")
OUT = os.path.join(ROOT, "tests", "w14_kitty_data.mojo")

# Decode-case tags (which requirement a row pins).
TAG_059 = 0
TAG_060 = 1
TAG_061 = 2
TAG_062 = 3
TAG_063 = 4
TAG_064 = 5
TAG_065 = 6



_HELPERS = [
    "",
    "",
    "def _strs(*xs: String) -> List[String]:",
    "    var out = List[String](capacity=len(xs))",
    "    for s in xs:",
    "        out.append(String(s))",
    "    return out^",
    "",
    "",
    "def _ints(*xs: Int) -> List[Int]:",
    "    var out = List[Int](capacity=len(xs))",
    "    for v in xs:",
    "        out.append(v)",
    "    return out^",
]

def mojo_str(s):
    """Escape a Python str as a Mojo string literal.

    Control characters become \\xNN escapes (Mojo hex escapes are code
    points; for the ASCII range the code point equals the byte). Everything
    else, including non-ASCII, is emitted verbatim as UTF-8."""
    out = []
    for ch in s:
        o = ord(ch)
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif o < 0x20 or o == 0x7F:
            out.append("\\x%02x" % o)
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def unquote_go(s):
    """Turn a Go %q repr into the Python string it quotes (backslash-xNN
    escapes, quoted quotes, C0 shorthands and raw UTF-8)."""
    body = s[1:-1]
    out = []
    i = 0
    simple = {"a": chr(7), "b": chr(8), "f": chr(12), "n": chr(10),
              "r": chr(13), "t": chr(9), "v": chr(11)}
    BS = chr(92)  # backslash
    while i < len(body):
        ch = body[i]
        if ch == BS and i + 1 < len(body):
            nxt = body[i + 1]
            if nxt == "x":
                out.append(chr(int(body[i + 2 : i + 4], 16)))
                i += 4
                continue
            if nxt == "u":
                out.append(chr(int(body[i + 2 : i + 6], 16)))
                i += 6
                continue
            if nxt == "U":
                out.append(chr(int(body[i + 2 : i + 10], 16)))
                i += 10
                continue
            if nxt == '"':
                out.append('"')
                i += 2
                continue
            if nxt == BS:
                out.append(BS)
                i += 2
                continue
            if nxt in simple:
                out.append(simple[nxt])
                i += 2
                continue
        out.append(ch)
        i += 1
    return "".join(out)


def _bytes(hx):
    ints = ", ".join("0x%02x" % b for b in bytes.fromhex(hx))
    return "bytes(%s)" % ints


def key_fields(ev):
    """The Key fields of a golden key event, with defaults."""
    return (
        ev.get("code", 0),
        ev.get("mod", 0),
        ev.get("text", ""),
        ev.get("shifted_code", 0),
        ev.get("base_code", 0),
        ev.get("is_repeat", False),
        ev.get("string", ""),
        ev.get("keystroke", ""),
    )


def struct_tag(repr_s):
    """Which requirement a decode row pins, from its input shape."""
    s = unquote_go(repr_s)
    if s.startswith("\x1b[?"):
        return TAG_065  # keyboard-enhancements report
    assert s.startswith("\x1b[")
    if s.endswith("u"):
        fields = s[2:-1]
        parts = fields.split(";")
        if len(parts) == 1:
            return TAG_059  # plain code, or shifted/base sub-parameters
        if len(parts) == 2:
            if ":" in parts[1]:
                return TAG_061  # mods:event-type
            return TAG_060  # modifiers only
        return TAG_062  # third text field
    return TAG_064  # CSI ~ / letter keys with the kitty event type


def emit_decode_case(out, name, hx, n, ev, tag):
    kind = ev["type"]
    if kind in ("KeyPress", "KeyRelease"):
        kd = 0 if kind == "KeyPress" else 1
        code, mod, text, shifted, base, is_rep, string, keystroke = key_fields(ev)
        out.append(
            "    DecodeCase(%s, %s, %d, %d, %d, %d, %d, %s, %d, %d, %s, %s, %s, %d, %s),"
            % (
                mojo_str(name),
                _bytes(hx),
                tag,
                kd,
                n,
                code,
                mod,
                mojo_str(text),
                shifted,
                base,
                "True" if is_rep else "False",
                mojo_str(string),
                mojo_str(keystroke),
                0,
                mojo_str(""),
            )
        )
    elif kind == "KeyboardEnhancements":
        out.append(
            "    DecodeCase(%s, %s, %d, %d, %d, %d, %d, %s, %d, %d, %s, %s, %s, %d, %s),"
            % (
                mojo_str(name),
                _bytes(hx),
                tag,
                2,
                n,
                0,
                0,
                mojo_str(""),
                0,
                0,
                "False",
                mojo_str(""),
                mojo_str(""),
                ev["flags"],
                mojo_str(""),
            )
        )
    else:  # Unknown (csi)
        raw = unquote_go(ev["bytes"]["repr"])
        assert ev["kind"] == "csi", ev
        out.append(
            "    DecodeCase(%s, %s, %d, %d, %d, %d, %d, %s, %d, %d, %s, %s, %s, %d, %s),"
            % (
                mojo_str(name),
                _bytes(hx),
                tag,
                3,
                n,
                0,
                0,
                mojo_str(""),
                0,
                0,
                "False",
                mojo_str(""),
                mojo_str(""),
                0,
                mojo_str(raw),
            )
        )


def load_decode_rows(path, wanted_hex=None):
    """(repr, hex, n, event, scan) rows from a decode golden, optionally
    filtered by input hex."""
    d = json.load(open(path))
    rows = []
    for c in d["cases"]:
        hx = c["input"]["hex"]
        if wanted_hex is not None and hx not in wanted_hex:
            continue
        assert len(c["decode"]) == 1, c["input"]["repr"]
        step = c["decode"][0]
        rows.append((c["input"]["repr"], hx, step["n"], step["event"], c["scan"]))
    return rows


def check_scan_agrees(name, n, ev, scan):
    """The scanner (lookup table + paste) emits the same single event for
    every complete single sequence this task consumes; assert it so the
    data module only carries one copy of each expectation."""
    assert scan["n"] == n, name
    assert scan["events"] == [ev], name


def emit_struct(out, name, fields, inits, doc=None):
    out.append("struct %s(Copyable, Movable):" % name)
    if doc:
        out.append('    """%s"""' % doc)
    for f, t in fields:
        out.append("    var %s: %s" % (f, t))
    out.append("")
    out.append("    def __init__(")
    out.append("        out self,")
    for f, t in fields:
        out.append("        %s: %s," % (f, t))
    out.append("    ):")
    for f, _t in fields:
        out.append("        self.%s = %s" % (f, f + (".copy()" if _t.startswith("List") else "")))
    out.append("")
    out.append("")


def main():
    # ---------------- decode cases ----------------
    kitty = load_decode_rows(os.path.join(GOLD, "decode/kitty_keyboard.json"))
    tilde_all = json.load(open(os.path.join(GOLD, "decode/csi_tilde_keys.json")))
    tilde_hexes = {
        c["input"]["hex"]
        for c in tilde_all["cases"]
        if b":" in bytes.fromhex(c["input"]["hex"])
    }
    tilde = load_decode_rows(
        os.path.join(GOLD, "decode/csi_tilde_keys.json"), wanted_hex=tilde_hexes
    )

    # TERM-063 (text generation) rows, duplicated under their own tag.
    term_063_hexes = {
        "1b5b353734303b3175",  # \x1b[57400;1u    kp1 -> "1"
        "1b5b35373339393b3275",  # \x1b[57399;2u   shift+kp0 -> "0"
        "1b5b39393b363575",  # \x1b[99;65u      caps lock + c -> "C"
        "1b5b39393b31323975",  # \x1b[99;129u    numlock + c -> "C"
        "1b5b35373339393b31323975",  # \x1b[57399;129u numlock + kp0 -> "0"
        "1b5b313039323a3a39373b3575",  # \x1b[1092::97;5u ф with base a
    }

    rows = []  # (repr, hex, n, ev, tag)
    for name, hx, n, ev, scan in kitty + tilde:
        check_scan_agrees(name, n, ev, scan)
        rows.append((name, hx, n, ev, struct_tag(name)))
    for name, hx, n, ev, scan in kitty:
        if hx in term_063_hexes:
            rows.append((name, hx, n, ev, TAG_063))

    out = []
    out.append('"""GENERATED FILE — do not edit by hand.')
    out.append("")
    out.append("Golden cases for tests/test_w14_kitty_keyboard.mojo (task W1.4, D16).")
    out.append("Source of truth: tests/goldens/ultraviolet/ (see the generator header")
    out.append("for the exact files and requirement IDs).")
    out.append("Regenerate with: python3 tools/goldens/gen_w14_data.py")
    out.append('"""')
    out.append("")
    out.append("from std.collections import List")
    out.append("")
    out.append("")
    out.append("def bytes(*bs: Int) -> List[UInt8]:")
    out.append("    var buf = List[UInt8]()")
    out.append("    for b in bs:")
    out.append("        buf.append(UInt8(b))")
    out.append("    return buf^")
    out.append("")
    for _h in _HELPERS:
        out.append(_h)
    out.append("")

    emit_struct(
        out,
        "DecodeCase",
        [
            ("name", "String"),
            ("data", "List[UInt8]"),
            ("tag", "Int"),
            ("kind", "Int"),  # 0 press, 1 release, 2 enhancements, 3 unknown
            ("n", "Int"),
            ("code", "Int"),
            ("mod_bits", "Int"),
            ("text", "String"),
            ("shifted_code", "Int"),
            ("base_code", "Int"),
            ("is_repeat", "Bool"),
            ("string", "String"),
            ("keystroke", "String"),
            ("flags", "Int"),  # KeyboardEnhancementsEvent flags
            ("raw", "String"),  # UnknownCsiEvent bytes
        ],
        None,
        doc="One decode expectation; tag selects the requirement "
        "(0 TERM-059, 1 TERM-060, 2 TERM-061, 3 TERM-062, 4 TERM-063,"
        " 5 TERM-064, 6 TERM-065).",
    )

    out.append("def decode_cases() -> List[DecodeCase]:")
    out.append("    var cases = List[DecodeCase](capacity=%d)" % len(rows))
    out.append("    cases.append(")
    for name, hx, n, ev, tag in rows:
        emit_decode_case(out, name, hx, n, ev, tag)
    out.append("    )")
    out.append("    return cases^")
    out.append("")
    out.append("")

    # ---------------- keyboard enhancements (TERM-065/TERM-066) ----------------
    ke = json.load(open(os.path.join(GOLD, "events/keyboard_enhancements.json")))
    emit_struct(
        out,
        "EnhancementsCase",
        [
            ("flags", "Int"),
            ("contains_1_and_2", "Bool"),
            ("disambiguation", "Bool"),
            ("key_releases", "Bool"),
            ("uniform_key_layout", "Bool"),
            ("new_rt", "Int"),
        ],
        None,
    )
    plain = [c for c in ke["cases"] if "struct" not in c]
    out.append("def enhancements_cases() -> List[EnhancementsCase]:")
    out.append("    var cases = List[EnhancementsCase](capacity=%d)" % len(plain))
    out.append("    cases.append(")
    for c in plain:
        out.append(
            "    EnhancementsCase(%d, %s, %s, %s, %s, %d),"
            % (
                c["flags"],
                "True" if c["event_contains_1_and_2"] else "False",
                "True" if c["event_disambiguation"] else "False",
                "True" if c["event_key_releases"] else "False",
                "True" if c["event_uniform_key_layout"] else "False",
                c["new_keyboard_enhancements_rt"],
            )
        )
    out.append("    )")
    out.append("    return cases^")
    out.append("")
    out.append("")

    emit_struct(
        out,
        "EnhancementsStructCase",
        [
            ("disambiguate", "Bool"),
            ("report_event_types", "Bool"),
            ("report_alternate_keys", "Bool"),
            ("report_all_keys_as_escape_codes", "Bool"),
            ("report_associated_text", "Bool"),
            ("flags", "Int"),
        ],
        None,
    )
    out.append("def enhancements_struct_case() -> EnhancementsStructCase:")
    st_rows = [c for c in ke["cases"] if "struct" in c]
    assert len(st_rows) == 1
    st = st_rows[0]["struct"]
    out.append(
        "    return EnhancementsStructCase(%s, %s, %s, %s, %s, %d)"
        % (
            "True" if "DisambiguateEscapeCodes" in st else "False",
            "True" if "ReportEventTypes" in st else "False",
            "True" if "ReportAlternateKeys" in st else "False",
            "True" if "ReportAllKeysAsEscapeCodes" in st else "False",
            "True" if "ReportAssociatedText" in st else "False",
            st_rows[0]["flags_of_struct"],
        )
    )
    out.append("")
    out.append("")

    # ---------------- keystroke codes (TERM-068) ----------------
    ks = json.load(open(os.path.join(GOLD, "keys/keystroke_codes.json")))
    out.append("def keystroke_mods() -> List[Int]:")
    out.append("    return _ints(%s)" % ", ".join(str(m) for m in ks["mods"]))
    out.append("")
    out.append("")
    emit_struct(
        out,
        "KeystrokeCase",
        [("code", "Int"), ("keystrokes", "List[String]")],
        None,
    )
    out.append("def keystroke_cases() -> List[KeystrokeCase]:")
    out.append("    var cases = List[KeystrokeCase](capacity=%d)" % len(ks["cases"]))
    out.append("    cases.append(")
    for c in ks["cases"]:
        kss = ", ".join(mojo_str(x) for x in c["keystrokes"])
        out.append("    KeystrokeCase(%d, _strs(%s))," % (c["code"], kss))
    out.append("    )")
    out.append("    return cases^")
    out.append("")
    out.append("")

    # ---------------- String vs Keystroke (TERM-068) ----------------
    sk = json.load(open(os.path.join(GOLD, "keys/string_and_keystroke.json")))
    emit_struct(
        out,
        "StringKeyCase",
        [
            ("code", "Int"),
            ("mod_bits", "Int"),
            ("text", "String"),
            ("shifted_code", "Int"),
            ("base_code", "Int"),
            ("string", "String"),
            ("keystroke", "String"),
        ],
        None,
    )
    out.append("def string_key_cases() -> List[StringKeyCase]:")
    out.append("    var cases = List[StringKeyCase](capacity=%d)" % len(sk["cases"]))
    out.append("    cases.append(")
    for c in sk["cases"]:
        out.append(
            "    StringKeyCase(%d, %d, %s, %d, %d, %s, %s),"
            % (
                c["code"],
                c.get("mod", 0),
                mojo_str(c.get("text", "")),
                c.get("shifted_code", 0),
                c.get("base_code", 0),
                mojo_str(c["string"]),
                mojo_str(c["keystroke"]),
            )
        )
    out.append("    )")
    out.append("    return cases^")
    out.append("")
    out.append("")

    # ---------------- MatchString (TERM-069) ----------------
    ms = json.load(open(os.path.join(GOLD, "keys/match_string.json")))
    specs = ms["specs"]
    out.append("def match_specs() -> List[String]:")
    out.append("    return _strs(%s)" % ", ".join(mojo_str(s) for s in specs))
    out.append("")
    out.append("")
    emit_struct(
        out,
        "MatchCase",
        [
            ("code", "Int"),
            ("mod_bits", "Int"),
            ("text", "String"),
            ("shifted_code", "Int"),
            ("base_code", "Int"),
            ("matches", "List[Int]"),
        ],
        None,
    )
    out.append("def match_cases() -> List[MatchCase]:")
    out.append("    var cases = List[MatchCase](capacity=%d)" % len(ms["cases"]))
    out.append("    cases.append(")
    for c in ms["cases"]:
        k = c["key"]
        idxs = [specs.index(m) for m in c["matches"]]
        out.append(
            "    MatchCase(%d, %d, %s, %d, %d, _ints(%s)),"
            % (
                k["code"],
                k.get("mod", 0),
                mojo_str(k.get("text", "")),
                k.get("shifted_code", 0),
                k.get("base_code", 0),
                ", ".join(str(i) for i in idxs),
            )
        )
    out.append("    )")
    out.append("    return cases^")
    out.append("")
    out.append("")

    # ---------------- mode encoder rows (TERM-067) ----------------
    me = json.load(open(os.path.join(GOLD, "encode/mode_encoders.json")))
    enc_rows = [c for c in me["cases"] if "EncodeKeyboardEnhancements" in c["name"]]
    emit_struct(out, "EncoderCase", [("flags", "Int"), ("out_bytes", "String")], None,
                doc="flags -1 is upstream's nil enhancements (the reset form).")
    out.append("def encoder_cases() -> List[EncoderCase]:")
    out.append("    var cases = List[EncoderCase](capacity=%d)" % len(enc_rows))
    out.append("    cases.append(")
    for c in enc_rows:
        nm = c["name"]
        flags = -1 if "nil" in nm else int(nm[nm.find("(") + 1 : nm.find(")")])
        out.append("    EncoderCase(%d, %s)," % (flags, mojo_str(c["result"]["out"])))
    out.append("    )")
    out.append("    return cases^")
    out.append("")
    out.append("")

    # ---------------- event methods (TERM-068 key rows) ----------------
    em = json.load(open(os.path.join(GOLD, "events/event_methods.json")))
    em_rows = [
        c for c in em["cases"] if c["event"]["type"] in ("KeyPress", "KeyRelease")
    ]
    emit_struct(
        out,
        "EventMethodCase",
        [
            ("is_release", "Bool"),
            ("code", "Int"),
            ("mod_bits", "Int"),
            ("text", "String"),
            ("string", "String"),
            ("match_ctrl_a", "Bool"),
        ],
        None,
    )
    out.append("def event_method_cases() -> List[EventMethodCase]:")
    out.append("    var cases = List[EventMethodCase](capacity=%d)" % len(em_rows))
    out.append("    cases.append(")
    for c in em_rows:
        ev = c["event"]
        out.append(
            "    EventMethodCase(%s, %d, %d, %s, %s, %s),"
            % (
                "True" if ev["type"] == "KeyRelease" else "False",
                ev["code"],
                ev.get("mod", 0),
                mojo_str(ev.get("text", "")),
                mojo_str(c["string"]),
                "True" if c.get("match_ctrl_a") else "False",
            )
        )
    out.append("    )")
    out.append("    return cases^")
    out.append("")


    # One append per case (List.append takes a single value).
    fixed = []
    for line in out:
        if line == "    cases.append(" or line == "    )":
            continue
        m = re.match(r"^    (\w+Case\(.*)\),$", line)
        if m:
            fixed.append("    cases.append(" + m.group(1) + "))")
        else:
            fixed.append(line)
    out = fixed

    with open(OUT, "w") as f:
        f.write("\n".join(out) + "\n")
    print(
        "wrote", OUT, len(out), "lines,", len(rows), "decode cases,",
        len(plain), "enhancement cases,", len(ks["cases"]), "keystroke cases",
    )


if __name__ == "__main__":
    main()
