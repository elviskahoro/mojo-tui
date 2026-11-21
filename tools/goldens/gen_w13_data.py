#!/usr/bin/env python3
"""Generate the W1.3 golden data module for tui (task W1.3, 00 §4.4-§4.5).

Reads the ultraviolet goldens checked in under tests/goldens/ultraviolet/
(generated upstream from the pinned Go sources; see tests/goldens/README.md)
and emits tests/w13_golden_data.mojo: one plain-Mojo data module the W1.3
test file asserts against, byte for byte.

Consumed goldens (requirement IDs in MANIFEST.tsv):
  decode/empty.json              TERM-031 (inlined in the test, not generated)
  decode/esc_prefix.json         TERM-032..TERM-035
  decode/high_bytes.json         TERM-033, TERM-036, TERM-045
  decode/ascii_bytes.json        TERM-037..TERM-041, TERM-043
  decode/utf8.json               TERM-044, TERM-045, TERM-034
  decode/csi_letter_keys.json    TERM-048, TERM-049, TERM-053 (+TERM-064 rows)
  decode/csi_tilde_keys.json     TERM-050, TERM-051 (+TERM-064/TERM-081 rows)
  decode/ss3_keys.json           TERM-052, TERM-033
  decode/modify_other_keys.json  TERM-055, TERM-056
  decode/legacy_builder.json     TERM-042
  decode/legacy_flags.json       TERM-037..TERM-039, TERM-042, TERM-050, TERM-058
  decode/sequences_and_partials.json  TERM-021, TERM-035, TERM-047, TERM-086, TERM-034
  keytable/default.json          TERM-057, TERM-058
  keytable/legacy_flag_diffs.json     TERM-042, TERM-057, TERM-058
  scan/split_reads.json          TERM-020, TERM-021, TERM-026, TERM-035, TERM-047, TERM-057, TERM-086

Events whose decoding belongs to a later wave (SGR/X10 mouse content and
OSC/DCS reply content -> W1.5/W1.6; win32 input -> deferred with Windows)
are emitted with tag -1: the test asserts only the consumed byte count for
them, which the W1.3 decoder must match exactly. Scan results are compared
event-for-event only when every event of the case is W1.3-owned.

Usage: python3 tools/goldens/gen_w13_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet")
OUT = os.path.join(ROOT, "tests", "w13_golden_data.mojo")

# Event tags mirroring tui.term.decoder EV_* values.
TAGS = {
    "KeyPress": 1,
    "KeyRelease": 2,
    "Unknown": 3,
    "Multi": 4,
    "CursorPosition": 5,
    "ModifyOtherKeys": 6,
    "PasteStart": 7,
    "PasteEnd": 8,
    "Paste": 9,
    "Focus": 10,
    "Blur": 11,
}
DEFERRED = -1
UNK_KINDS = {"raw": 0, "csi": 1, "ss3": 2, "osc": 3, "dcs": 4, "apc": 5, "pm": 6, "sos": 7}


def mojo_str(s):
    """A Mojo string literal for `s` using codepoint escapes."""
    out = []
    for ch in s:
        cp = ord(ch)
        if cp == 0x22:  # "
            out.append('\\"')
        elif cp == 0x5C:  # backslash
            out.append("\\\\")
        elif 0x20 <= cp < 0x7F:
            out.append(ch)
        elif cp <= 0xFFFF:
            out.append("\\u%04x" % cp)
        else:
            out.append("\\U%08x" % cp)
    return '"' + "".join(out) + '"'


def hexlit(h):
    return '"' + h + '"'


def ev_of(e):
    """(tag, mojo_ctor_call) for a golden event, or None when deferred."""
    if e is None:
        return (0, "_ev(0)")
    t = e.get("type")
    if t in ("KeyPress", "KeyRelease"):
        tag = TAGS[t]
        args = [str(tag), str(e.get("code", 0)), str(e.get("mod", 0))]
        args.append(mojo_str(e.get("text", "")))
        args.append(str(e.get("shifted_code", 0)))
        args.append(str(e.get("base_code", 0)))
        args.append("True" if e.get("is_repeat") else "False")
        args.append(mojo_str(e.get("string", "")))
        args.append(mojo_str(e.get("keystroke", "")))
        return (tag, "_ev_key(%s)" % ", ".join(args))
    if t == "Unknown":
        b = e.get("bytes")
        bh = b.get("hex") if isinstance(b, dict) else b
        kind = UNK_KINDS.get(e.get("kind"), 0)
        return (TAGS[t], "_ev_unk(%d, %s)" % (kind, hexlit(bh)))
    if t == "Multi":
        evs = e.get("events", [])
        kp = evs[0]
        cp = [x for x in evs if x.get("type") == "CursorPosition"]
        x = cp[0].get("x", 0) if cp else 0
        y = cp[0].get("y", 0) if cp else 0
        args = [str(kp.get("code", 0)), str(kp.get("mod", 0))]
        args.append(mojo_str(kp.get("text", "")))
        args.append(str(kp.get("shifted_code", 0)))
        args.append(str(kp.get("base_code", 0)))
        args.append(str(x))
        args.append(str(y))
        args.append(mojo_str(kp.get("string", "")))
        args.append(mojo_str(kp.get("keystroke", "")))
        return (TAGS[t], "_ev_multi(%s)" % ", ".join(args))
    if t == "CursorPosition":
        return (TAGS[t], "_ev_pos(%d, %d)" % (e.get("x", 0), e.get("y", 0)))
    if t == "ModifyOtherKeys":
        return (TAGS[t], "_ev_val(%d, %d)" % (TAGS[t], e.get("mode", 0)))
    if t == "Paste":
        return (TAGS[t], "_ev_text(%d, %s)" % (TAGS[t], mojo_str(e.get("content", ""))))
    if t in TAGS:
        return (TAGS[t], "_ev(%d)" % TAGS[t])
    return (DEFERRED, None)


def steps_of(case):
    """Decode steps as (n, tag, mojo_ctor) tuples."""
    out = []
    for st in case.get("decode", []):
        tag, ctor = ev_of(st.get("event"))
        out.append((st["n"], tag, ctor))
    return out


def scan_block(scan):
    """(n, [(tag, ctor)], has_data) for a golden scan block."""
    if not scan:
        return (0, [], False)
    evs = []
    for e in scan.get("events", []):
        tag, ctor = ev_of(e)
        evs.append((tag, ctor))
    return (scan.get("n", 0), evs, True)


def all_in_scope(tagged):
    return all(t != DEFERRED for t, _ in tagged)


def emit_case(c, legacy):
    h = c["input"]["hex"]
    steps = steps_of(c)
    scan_n, scan_evs, _ = scan_block(c.get("scan"))
    exp = c.get("scan", {}).get("expired")
    exp_n, exp_evs, has_exp = scan_block(exp if exp else None)
    compare = all_in_scope(scan_evs) and all_in_scope(exp_evs)
    parts = [
        str(legacy),
        hexlit(h),
        "_steps(%s)" % ", ".join(
            "_step(%d, %s)" % (n, ctor if ctor else "_ev(-1)") for n, t, ctor in steps
        )
        or "_steps()",
        "_scan(%d, %s)" % (scan_n, _evlist(scan_evs)),
        "_scan(%d, %s)" % (exp_n, _evlist(exp_evs)),
        "True" if has_exp else "False",
        "True" if compare else "False",
    ]
    return "    cases.append(_case(%s))" % ", ".join(parts)


def _evlist(evs):
    if not evs:
        return "_evlist()"
    ctors = [c if c is not None else "_ev(-1)" for _, c in evs]
    return "_evlist(%s)" % ", ".join(ctors)


def emit_fn(name, cases, legacy, doc):
    lines = []
    lines.append("def %s() raises -> List[W13Case]:" % name)
    lines.append('    """%s"""' % doc)
    lines.append("    var cases = List[W13Case]()")
    for c in cases:
        lines.append(emit_case(c, legacy))
    lines.append("    return cases^")
    lines.append("")
    return "\n".join(lines)


def load(rel):
    with open(os.path.join(GOLD, rel)) as f:
        return json.load(f)


def main():
    out = []
    out.append('"""GENERATED FILE — do not edit by hand.')
    out.append("")
    out.append("Goldens for the W1.3 tests (task W1.3, 00 §4.4-§4.5), converted")
    out.append("from the ultraviolet golden JSON checked in under")
    out.append("tests/goldens/ultraviolet/ (decode/, keytable/, scan/; see")
    out.append("tests/goldens/README.md for provenance). Regenerate with")
    out.append("`python3 tools/goldens/gen_w13_data.py`.")
    out.append("")
    out.append("Event tags mirror tui.term.decoder: 1 KeyPress, 2 KeyRelease,")
    out.append("3 Unknown, 4 Multi (KeyPress+CPR), 5 CursorPosition,")
    out.append("6 ModifyOtherKeys, 7 PasteStart, 8 PasteEnd, 9 Paste, 10 Focus,")
    out.append("11 Blur. Tag -1 marks an event whose decoding belongs to a")
    out.append("later wave (mouse/reply content, win32): only its consumed byte")
    out.append("count is asserted. `compare_scan` is False when a scan result")
    out.append("contains such an event.")
    out.append('"""')
    out.append("")
    out.append("from std.collections import List")
    out.append("")
    out.append("")
    out.append("# --- data shapes (plain values; the test file constructs decoders) ---")
    out.append("")
    out.append(r"""
struct W13Ev(Copyable, Movable):
    var tag: Int
    var code: Int
    var mod: Int
    var text: String
    var shifted: Int
    var base: Int
    var repeat_: Bool
    var str_: String
    var ks_: String
    var unk_kind: Int
    var unk_bytes: List[UInt8]
    var x: Int
    var y: Int
    var value: Int

    def __init__(out self):
        self.tag = 0
        self.code = 0
        self.mod = 0
        self.text = ""
        self.shifted = 0
        self.base = 0
        self.repeat_ = False
        self.str_ = ""
        self.ks_ = ""
        self.unk_kind = 0
        self.unk_bytes = List[UInt8]()
        self.x = 0
        self.y = 0
        self.value = 0


def _ev(tag: Int) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    return e^


def _ev_key(
    tag: Int,
    code: Int,
    mod: Int,
    text: String,
    shifted: Int,
    base: Int,
    rep: Bool,
    str_: String,
    ks_: String,
) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    e.code = code
    e.mod = mod
    e.text = text
    e.shifted = shifted
    e.base = base
    e.repeat_ = rep
    e.str_ = str_
    e.ks_ = ks_
    return e^


def _ev_unk(kind: Int, hex_: String) -> W13Ev:
    var e = W13Ev()
    e.tag = 3
    e.unk_kind = kind
    e.unk_bytes = _hbytes(hex_)
    return e^


def _ev_multi(
    code: Int,
    mod: Int,
    text: String,
    shifted: Int,
    base: Int,
    x: Int,
    y: Int,
    str_: String,
    ks_: String,
) -> W13Ev:
    var e = W13Ev()
    e.tag = 4
    e.code = code
    e.mod = mod
    e.text = text
    e.shifted = shifted
    e.base = base
    e.x = x
    e.y = y
    e.str_ = str_
    e.ks_ = ks_
    return e^


def _ev_pos(x: Int, y: Int) -> W13Ev:
    var e = W13Ev()
    e.tag = 5
    e.x = x
    e.y = y
    return e^


def _ev_val(tag: Int, value: Int) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    e.value = value
    return e^


def _ev_text(tag: Int, text: String) -> W13Ev:
    var e = W13Ev()
    e.tag = tag
    e.text = text
    return e^


def _hval(ch: Int) -> Int:
    if ch >= 0x30 and ch <= 0x39:
        return ch - 0x30
    if ch >= 0x61 and ch <= 0x66:
        return ch - 0x57
    if ch >= 0x41 and ch <= 0x46:
        return ch - 0x37
    return 0


def _hbytes(hex_: String) -> List[UInt8]:
    var bs = List[UInt8]()
    for b in hex_.bytes():
        bs.append(b)
    var out = List[UInt8]()
    var i = 0
    var n = len(bs)
    while i + 1 < n:
        var hi = _hval(Int(bs[i]))
        var lo = _hval(Int(bs[i + 1]))
        out.append(UInt8(hi * 16 + lo))
        i += 2
    return out^


def _evlist(*evs: W13Ev) -> List[W13Ev]:
    var out = List[W13Ev]()
    for e in evs:
        out.append(e.copy())
    return out^


struct W13Step(Copyable, Movable):
    var n: Int
    var ev: W13Ev

    def __init__(out self, n: Int, ev: W13Ev):
        self.n = n
        self.ev = ev.copy()


def _step(n: Int, ev: W13Ev) -> W13Step:
    return W13Step(n, ev)


def _steps(*steps: W13Step) -> List[W13Step]:
    var out = List[W13Step]()
    for s in steps:
        out.append(s.copy())
    return out^


struct W13Scan(Copyable, Movable):
    var n: Int
    var events: List[W13Ev]

    def __init__(out self, n: Int, events: List[W13Ev]):
        self.n = n
        self.events = events.copy()


def _scan(n: Int, events: List[W13Ev]) -> W13Scan:
    return W13Scan(n, events.copy())


struct W13Case(Copyable, Movable):
    var legacy: Int
    var input: List[UInt8]
    var steps: List[W13Step]
    var scan: W13Scan
    var scan_expired: W13Scan
    var has_expired: Bool
    var compare_scan: Bool

    def __init__(
        out self,
        legacy: Int,
        input: String,
        steps: List[W13Step],
        scan: W13Scan,
        scan_expired: W13Scan,
        has_expired: Bool,
        compare_scan: Bool,
    ):
        self.legacy = legacy
        self.input = _hbytes(input)
        self.steps = steps.copy()
        self.scan = scan.copy()
        self.scan_expired = scan_expired.copy()
        self.has_expired = has_expired
        self.compare_scan = compare_scan


def _case(
    legacy: Int,
    input: String,
    steps: List[W13Step],
    scan: W13Scan,
    scan_expired: W13Scan,
    has_expired: Bool,
    compare_scan: Bool,
) -> W13Case:
    return W13Case(
        legacy, input, steps, scan, scan_expired, has_expired, compare_scan
    )
""".strip())
    out.append("")
    out.append("")

    # --- decode golden files ---
    files = [
        ("w13_ascii_cases", "decode/ascii_bytes.json", 0,
         "decode/ascii_bytes.json: every single byte 0x00-0x7F."),
        ("w13_esc_prefix_cases", "decode/esc_prefix.json", 0,
         "decode/esc_prefix.json: ESC followed by every ASCII byte plus ESC-ESC and ESC+UTF-8."),
        ("w13_high_bytes_cases", "decode/high_bytes.json", 0,
         "decode/high_bytes.json: every single byte 0x80-0xFF and ESC+C1."),
        ("w13_utf8_cases", "decode/utf8.json", 0,
         "decode/utf8.json: UTF-8 runes, grapheme clusters, truncated and invalid input."),
        ("w13_csi_letter_cases", "decode/csi_letter_keys.json", 0,
         "decode/csi_letter_keys.json: CSI letter keys with xterm modifiers and the F3/CPR ambiguity."),
        ("w13_csi_tilde_cases", "decode/csi_tilde_keys.json", 0,
         "decode/csi_tilde_keys.json: CSI tilde keys, rxvt finals, paste markers, kitty event types."),
        ("w13_ss3_cases", "decode/ss3_keys.json", 0,
         "decode/ss3_keys.json: SS3 cursor, function and keypad keys; 8-bit SS3."),
        ("w13_modify_other_keys_cases", "decode/modify_other_keys.json", 0,
         "decode/modify_other_keys.json: xterm modifyOtherKeys and XTQMODKEYS replies."),
        ("w13_partial_cases", "decode/sequences_and_partials.json", 0,
         "decode/sequences_and_partials.json: concatenated and partial input."),
    ]
    for fn, rel, legacy, doc in files:
        d = load(rel)
        out.append(emit_fn(fn, d.get("cases", []), legacy, doc))

    # legacy flags: one case per (input, flag set); bits come from flag_sets.
    d = load("decode/legacy_flags.json")
    bits_of = {fs["name"]: fs["bits"] for fs in d["flag_sets"]}
    lines = []
    lines.append("def w13_legacy_flag_cases() raises -> List[W13Case]:")
    lines.append('    """decode/legacy_flags.json: the same inputs under each LegacyKeyEncoding flag alone and all together."""')
    lines.append("    var cases = List[W13Case]()")
    for c in d["cases"]:
        legacy = bits_of[c["flags_name"]]
        lines.append(emit_case(c, legacy))
    lines.append("    return cases^")
    lines.append("")
    out.append("\n".join(lines))

    # legacy builder.
    d = load("decode/legacy_builder.json")
    lines = []
    lines.append("struct W13BuilderMethod(Copyable, Movable):")
    lines.append("    var name: String")
    lines.append("    var set_from_0: Int")
    lines.append("    var set_from_all: Int")
    lines.append("    var clear_from_0: Int")
    lines.append("    var clear_from_all: Int")
    lines.append("")
    lines.append("    def __init__(out self, name: String, a: Int, b: Int, c: Int, dd: Int):")
    lines.append("        self.name = name")
    lines.append("        self.set_from_0 = a")
    lines.append("        self.set_from_all = b")
    lines.append("        self.clear_from_0 = c")
    lines.append("        self.clear_from_all = dd")
    lines.append("")
    lines.append("")
    lines.append("def w13_legacy_builder() raises -> Tuple[Int, List[W13BuilderMethod]]:")
    lines.append('    """decode/legacy_builder.json: LegacyKeyEncoding builder set/clear bits."""')
    lines.append("    var methods = List[W13BuilderMethod]()")
    for m in d["methods"]:
        lines.append(
            "    methods.append(W13BuilderMethod(%s, %d, %d, %d, %d))"
            % (mojo_str(m["method"]), m["set_from_0"], m["set_from_all"], m["clear_from_0"], m["clear_from_all"])
        )
    lines.append("    return (%d, methods^)" % d["all"])
    lines.append("")
    out.append("\n".join(lines))

    # keytable default.
    d = load("keytable/default.json")
    lines = []
    lines.append("struct W13KeyEntry(Copyable, Movable):")
    lines.append("    var seq: List[UInt8]")
    lines.append("    var code: Int")
    lines.append("    var mod: Int")
    lines.append("    var text: String")
    lines.append("    var shifted: Int")
    lines.append("    var base: Int")
    lines.append("    var decoder_agrees: Bool")
    lines.append("")
    lines.append("    def __init__(out self, seq: String, code: Int, mod: Int, text: String, shifted: Int, base: Int, agrees: Bool):")
    lines.append("        self.seq = _hbytes(seq)")
    lines.append("        self.code = code")
    lines.append("        self.mod = mod")
    lines.append("        self.text = text")
    lines.append("        self.shifted = shifted")
    lines.append("        self.base = base")
    lines.append("        self.decoder_agrees = agrees")
    lines.append("")
    lines.append("")
    lines.append("def _ke(seq: String, code: Int, mod: Int, text: String, shifted: Int, base: Int, agrees: Bool) -> W13KeyEntry:")
    lines.append("    return W13KeyEntry(seq, code, mod, text, shifted, base, agrees)")
    lines.append("")
    lines.append("")
    lines.append("def w13_keytable_cases() raises -> List[W13KeyEntry]:")
    lines.append('    """keytable/default.json: the default lookup table, sorted by sequence."""')
    lines.append("    var entries = List[W13KeyEntry]()")
    for c in d["cases"]:
        k = c["key"]
        lines.append(
            "    entries.append(_ke(%s, %d, %d, %s, %d, %d, %s))"
            % (
                hexlit(c["seq"]["hex"]),
                k.get("code", 0),
                k.get("mod", 0),
                mojo_str(k.get("text", "")),
                k.get("shifted_code", 0),
                k.get("base_code", 0),
                "True" if c.get("decoder_agrees", True) else "False",
            )
        )
    lines.append("    return entries^")
    lines.append("")
    out.append("\n".join(lines))

    # keytable flag diffs.
    d = load("keytable/legacy_flag_diffs.json")
    lines = []
    lines.append("struct W13KeyChange(Copyable, Movable):")
    lines.append("    var seq: String")
    lines.append("    var from_code: Int")
    lines.append("    var from_mod: Int")
    lines.append("    var to_code: Int")
    lines.append("    var to_mod: Int")
    lines.append("")
    lines.append("    def __init__(out self, seq: String, fc: Int, fm: Int, tc: Int, tm: Int):")
    lines.append("        self.seq = seq")
    lines.append("        self.from_code = fc")
    lines.append("        self.from_mod = fm")
    lines.append("        self.to_code = tc")
    lines.append("        self.to_mod = tm")
    lines.append("")
    lines.append("")
    lines.append("def _kc(seq: String, fc: Int, fm: Int, tc: Int, tm: Int) -> W13KeyChange:")
    lines.append("    return W13KeyChange(seq, fc, fm, tc, tm)")
    lines.append("")
    lines.append("")
    lines.append("struct W13FlagDiff(Copyable, Movable):")
    lines.append("    var flags: String")
    lines.append("    var bits: Int")
    lines.append("    var count: Int")
    lines.append("    var added: Int")
    lines.append("    var removed: Int")
    lines.append("    var changed: List[W13KeyChange]")
    lines.append("")
    lines.append("    def __init__(out self, flags: String, bits: Int, count: Int, added: Int, removed: Int, changed: List[W13KeyChange]):")
    lines.append("        self.flags = flags")
    lines.append("        self.bits = bits")
    lines.append("        self.count = count")
    lines.append("        self.added = added")
    lines.append("        self.removed = removed")
    lines.append("        self.changed = changed.copy()")
    lines.append("")
    lines.append("")
    lines.append("def w13_keytable_flag_diffs() raises -> List[W13FlagDiff]:")
    lines.append('    """keytable/legacy_flag_diffs.json: how each flag changes the default table."""')
    lines.append("    var diffs = List[W13FlagDiff]()")
    for row in d:
        changes = []
        for ch in row.get("changed", []):
            changes.append(
                "_kc(%s, %d, %d, %d, %d)"
                % (
                    hexlit(ch["seq"]["hex"]),
                    ch["from"].get("code", 0),
                    ch["from"].get("mod", 0),
                    ch["to"].get("code", 0),
                    ch["to"].get("mod", 0),
                )
            )
        lines.append(
            "    diffs.append(W13FlagDiff(%s, %d, %d, %d, %d, _kclist(%s)))"
            % (
                mojo_str(row["flags"]),
                row["bits"],
                row["count"],
                len(row.get("added", [])),
                len(row.get("removed", [])),
                ", ".join(changes),
            )
        )
    lines.append("    return diffs^")
    lines.append("")
    lines.append("def _kclist(*changes: W13KeyChange) -> List[W13KeyChange]:")
    lines.append("    var out = List[W13KeyChange]()")
    lines.append("    for c in changes:")
    lines.append("        out.append(c.copy())")
    lines.append("    return out^")
    lines.append("")
    out.append("\n".join(lines))

    # split reads (scanner feeding).
    d = load("scan/split_reads.json")
    lines = []
    lines.append("struct W13SplitStep(Copyable, Movable):")
    lines.append("    var op: Int  # 0 feed, 1 timeout/eof flush")
    lines.append("    var bytes_hex: String  # empty for flush ops")
    lines.append("    var n: Int")
    lines.append("    var events: List[W13Ev]")
    lines.append("    var buffered_hex: String")
    lines.append("    var compare_events: Bool")
    lines.append("")
    lines.append("    def __init__(out self, op: Int, bytes_hex: String, n: Int, events: List[W13Ev], buffered_hex: String, compare_events: Bool):")
    lines.append("        self.op = op")
    lines.append("        self.bytes_hex = bytes_hex")
    lines.append("        self.n = n")
    lines.append("        self.events = events.copy()")
    lines.append("        self.buffered_hex = buffered_hex")
    lines.append("        self.compare_events = compare_events")
    lines.append("")
    lines.append("")
    lines.append("struct W13SplitCase(Copyable, Movable):")
    lines.append("    var name: String")
    lines.append("    var steps: List[W13SplitStep]")
    lines.append("")
    lines.append("    def __init__(out self, name: String, steps: List[W13SplitStep]):")
    lines.append("        self.name = name")
    lines.append("        self.steps = steps.copy()")
    lines.append("")
    lines.append("")
    lines.append("def _sstep(op: Int, bytes_hex: String, n: Int, events: List[W13Ev], buffered_hex: String, compare_events: Bool) -> W13SplitStep:")
    lines.append("    return W13SplitStep(op, bytes_hex, n, events, buffered_hex, compare_events)")
    lines.append("")
    lines.append("")
    lines.append("def w13_split_read_cases() raises -> List[W13SplitCase]:")
    lines.append('    """scan/split_reads.json: chunked feeds and escape-timeout flushes through one scanner."""')
    lines.append("    var cases = List[W13SplitCase]()")
    for c in d["cases"]:
        # The win32-input-mode case is deferred with Windows (D10): every
        # step compares the consumed length only.
        is_win32 = "win32" in c["name"]
        step_lines = []
        for st in c["steps"]:
            evs = []
            for e in st.get("events", []):
                tag, ctor = ev_of(e)
                evs.append((tag, ctor))
            # Consuming bytes while emitting nothing is the win32
            # deserializer's internal buffering: compare the consumed
            # length only.
            compare = (
                all_in_scope(evs)
                and not is_win32
                and not (st["n"] > 0 and not evs)
            )
            bh = st["bytes"]["hex"] if st.get("bytes") else ""
            bufh = st["buffered"]["hex"] if st.get("buffered") else ""
            op = 0 if st["op"] == "feed" else 1
            step_lines.append(
                "    _sstep(%d, %s, %d, %s, %s, %s)"
                % (op, hexlit(bh), st["n"], _evlist(evs), hexlit(bufh), "True" if compare else "False")
            )
        lines.append("    cases.append(W13SplitCase(%s, _slist(%s)))" % (mojo_str(c["name"]), ", ".join(step_lines)))
    lines.append("    return cases^")
    lines.append("")
    lines.append("def _slist(*steps: W13SplitStep) -> List[W13SplitStep]:")
    lines.append("    var out = List[W13SplitStep]()")
    lines.append("    for s in steps:")
    lines.append("        out.append(s.copy())")
    lines.append("    return out^")
    lines.append("")
    out.append("\n".join(lines))

    with open(OUT, "w") as f:
        f.write("\n".join(out) + "\n")
    print("wrote", OUT, os.path.getsize(OUT), "bytes")


if __name__ == "__main__":
    main()
