#!/usr/bin/env python3
"""Generate the W1.6 golden data module for tui (task W1.6, 00 §4.9).

Reads the ultraviolet goldens checked in under tests/goldens/ultraviolet/
(generated upstream from the pinned Go sources; see tests/goldens/README.md)
and emits tests/w16_replies_data.mojo: one plain-Mojo data module the W1.6
test file asserts against, byte for byte through canonical event strings.

Consumed goldens (requirement IDs in MANIFEST.tsv); the W1.3/W1.5-owned
rows of the shared files are left to the tasks that own them (CPR/DECXCPR
and the F3 ambiguity are TERM-053/054 (W1.3), focus/blur and the
colour-scheme DSR are TERM-083/084 (W1.5)):

  decode/replies.json     cases 18..95   TERM-085..TERM-100 (00 §4.9)
  decode/win32_input.json all 27 cases   TERM-099 (case 25's scan needs the
                                         Kitty CSI u parser, W1.4: deferred)
  events/event_methods.json colour rows TERM-088 (nil rows use the fixed
                                         behaviour: nil counts as dark)
  scan/split_reads.json   cases 4,6,7,23 TERM-086 wait/expiry + the win32
                                         surrogate recombination

Two upstream panics are recorded in the goldens and fixed here (D6): the
scanner panic on a CSI with more than 32 parameters (replies case 94) and
String()/IsDark() on a nil colour (event_methods). The fixed expectations
are emitted, never the panics.

Usage: python3 tools/goldens/gen_w16_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet")
OUT = os.path.join(ROOT, "tests", "w16_replies_data.mojo")

MOD_NAMES = ["shift", "alt", "ctrl", "meta", "hyper", "super", "capslock", "numlock", "scrolllock"]


def fstr(s: str) -> str:
    """A text field: printable ASCII quoted, anything else as hex."""
    if all(0x20 <= ord(c) <= 0x7E for c in s):
        return '"' + s + '"'
    return "hex:" + s.encode("utf-8", "surrogatepass").hex()


def mod_str(m: int) -> str:
    out = str(m)
    names = [n for i, n in enumerate(MOD_NAMES) if m & (1 << i)]
    if names:
        out += "(" + ",".join(names) + ")"
    return out


def key_str(typ: str, ev: dict) -> str:
    out = typ
    out += " code=" + str(ev.get("code", 0))
    out += " base=" + str(ev.get("base_code", 0))
    out += " shifted=" + str(ev.get("shifted_code", 0))
    if ev.get("is_repeat"):
        out += " repeat=true"
    out += " text=" + fstr(ev.get("text", ""))
    out += " mod=" + mod_str(ev.get("mod", 0))
    out += " name=" + fstr(ev.get("code_name", ""))
    out += " str=" + fstr(ev.get("string", ""))
    out += " ks=" + fstr(ev.get("keystroke", ""))
    return out


def color_str(typ: str, ev: dict) -> str:
    """TERM-088 rows; a nil colour uses the fixed behaviour (dark, "")."""
    c = ev.get("color")
    if c is None:
        rgba, s, dark = "none", "", True
    else:
        rgba = c["rgba"]
        s = ev.get("string", "")
        if not isinstance(s, str):
            s = ""  # upstream panic; fixed
        dark = ev.get("is_dark")
        if not isinstance(dark, bool):
            dark = True  # upstream panic/missing; fixed
    return f"{typ} color={rgba} dark={str(dark).lower()} str={fstr(s)}"


def ints_str(items) -> str:
    return "[" + ",".join(str(i) for i in items) + "]"


def bytes_field(obj) -> str:
    """A golden `bytes` object or plain string rendered as field text."""
    if isinstance(obj, dict):
        raw = bytes.fromhex(obj["hex"])
        s = raw.decode("utf-8", "surrogatepass")
    else:
        s = obj
    return fstr(s)


def raw_hex(obj) -> str:
    if isinstance(obj, dict):
        return obj["hex"]
    return obj.encode("utf-8", "surrogatepass").hex()


def event_str(ev: dict) -> str:
    t = ev["type"]
    if t in ("KeyPress", "KeyRelease"):
        return key_str(t, ev)
    if t == "Multi":
        return "Multi[" + ";".join(event_str(e) for e in ev["events"]) + "]"
    if t == "Unknown":
        kind = ev.get("kind", "raw")
        return f"Unknown kind={kind} bytes=hex:{raw_hex(ev['bytes'])}"
    if t == "Ignored":
        return f"Ignored bytes=hex:{raw_hex(ev['bytes'])}"
    if t in ("Foreground", "Background", "Cursor", "ForegroundColor", "BackgroundColor", "CursorColor"):
        if t in ("Foreground", "Background", "Cursor"):
            t += "Color"
        return color_str(t, ev)
    if t == "Clipboard":
        return f"Clipboard sel={fstr(ev.get('selection',''))} content={bytes_field(ev.get('content',''))}"
    if t == "ProgramStatusSupport":
        return "ProgramStatusSupport"
    if t == "PrimaryDeviceAttributes":
        return "DA1 params=" + ints_str(ev["params"])
    if t == "SecondaryDeviceAttributes":
        return "DA2 params=" + ints_str(ev["params"])
    if t == "TertiaryDeviceAttributes":
        return "DA3 unit=" + bytes_field(ev.get("unit_id", ""))
    if t == "TerminalVersion":
        return "TerminalVersion name=" + fstr(ev.get("name", ""))
    if t == "Capability":
        return "Capability content=" + fstr(ev.get("content", ""))
    if t == "ModeReport":
        return (
            f"ModeReport mode={ev['mode']} value={ev['value']} "
            f"private={str(ev.get('private', False)).lower()}"
        )
    if t in ("PixelSize", "CellSize", "WindowSize"):
        return f"{t} w={ev['width']} h={ev['height']}"
    if t == "WindowOp":
        return f"WindowOp op={ev['op']} args=" + ints_str(ev.get("args", []))
    if t == "KittyGraphics":
        opts = ev.get("options") or {}
        opt_s = "[" + ",".join(f"{k}={v}" for k, v in sorted(opts.items())) + "]"
        return f"KittyGraphics options={opt_s} payload=" + bytes_field(
            ev.get("payload", "")
        )
    if t == "CursorPosition":
        return f"CursorPosition x={ev.get('x',0)} y={ev.get('y',0)}"
    if t in ("Focus", "Blur"):
        return t
    if t in ("DarkColorScheme", "LightColorScheme"):
        return t
    raise ValueError(f"unhandled event type {t}")


def decode_steps(case: dict):
    steps = []
    for st in case["decode"]:
        ev = st["event"]
        steps.append((st["n"], event_str(ev)))
    return steps


def scan_part(scan: dict):
    n = scan["n"]
    events = [event_str(e) for e in scan.get("events", [])]
    panic = "panic" in scan
    expired = None
    if "expired" in scan:
        ex = scan["expired"]
        expired = (ex["n"], [event_str(e) for e in ex.get("events", [])], "panic" in ex)
    return n, events, panic, expired


def moj(s: str) -> str:
    """A Mojo string literal for arbitrary text (hex fallback)."""
    try:
        s.encode("ascii")
        return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
    except UnicodeEncodeError:
        return "String(unsafe_from_utf8=hex_to_bytes(" + '"' + s.encode("utf-8", "surrogatepass").hex() + '"))'


def emit_case(w, idx, case, defer_scan=False):
    w.append("    _ = cases.append(")
    w.append("    W16Case(")
    w.append(f"        idx={idx},")
    w.append(f"        input_hex={moj(case['input']['hex'])},")
    steps = decode_steps(case)
    if steps:
        w.append("        steps=List[W16Step](")
        w.append("            [")
        for n, es in steps:
            w.append(
                f"            W16Step(n={n}, events=List[String]([{', '.join(moj(e) for e in [es])}])),"
            )
        w.append("            ]")
        w.append("        ),")
    if defer_scan:
        w.append("        scan_deferred=True,")
    else:
        n, events, panic, expired = scan_part(case["scan"])
        w.append("        scan_n=%d," % n)
        if events:
            w.append("        scan_events=List[String]([%s])," % ", ".join(moj(e) for e in events))
        else:
            w.append("        scan_events=List[String](),")
        w.append("        scan_panic=%s," % ("True" if panic else "False"))
        if expired is None:
            w.append("        scan_has_expired=False,")
            w.append("        scan_expired_n=0,")
            w.append("        scan_expired_events=List[String](),")
        else:
            w.append("        scan_has_expired=True,")
            w.append("        scan_expired_n=%d," % expired[0])
            if expired[1]:
                w.append(
                    "        scan_expired_events=List[String]([%s]),"
                    % ", ".join(moj(e) for e in expired[1])
                )
            else:
                w.append("        scan_expired_events=List[String](),")
            w.append("        scan_expired_panic=%s," % ("True" if expired[2] else "False"))
    w.append("    )")
    w.append("    )")


def main():
    replies = json.load(open(os.path.join(GOLD, "decode", "replies.json")))
    win32 = json.load(open(os.path.join(GOLD, "decode", "win32_input.json")))
    methods = json.load(open(os.path.join(GOLD, "events", "event_methods.json")))
    splits = json.load(open(os.path.join(GOLD, "scan", "split_reads.json")))

    w = []
    w.append('"""GENERATED FILE — do not edit by hand.')
    w.append("")
    w.append("Goldens for the W1.6 tests (task W1.6, 00 §4.9), converted from the")
    w.append("ultraviolet golden JSON checked in under tests/goldens/ultraviolet/")
    w.append("(decode/replies.json cases 18..95, decode/win32_input.json, the colour")
    w.append("rows of events/event_methods.json, scan/split_reads.json cases 4, 6, 7")
    w.append("and 23; see tests/goldens/README.md for provenance). Regenerate with")
    w.append("`python3 tools/goldens/gen_w16_data.py`.")
    w.append("")
    w.append('Events are compared as canonical strings rendered by describe_event in')
    w.append("tests/test_w16_replies.mojo; the generator renders the same shape from")
    w.append("the golden JSON. Upstream panics (the >32-param CSI scanner crash, nil")
    w.append("colour String()/IsDark()) are recorded as scan_panic/scan_expired_panic")
    w.append("flags and fixed colour expectations, never as expected behaviour.")
    w.append('"""')
    w.append("")
    w.append("from std.collections import List")
    w.append("")
    w.append("")
    w.append("struct W16Step(Copyable, Movable):")
    w.append("    var n: Int")
    w.append("    var events: List[String]")
    w.append("")
    w.append("    def __init__(out self, n: Int, var events: List[String]):")
    w.append("        self.n = n")
    w.append("        self.events = events^")
    w.append("")
    w.append("")
    w.append("struct W16Case(Copyable, Movable):")
    w.append("    var idx: Int")
    w.append("    var input_hex: String")
    w.append("    var steps: List[W16Step]")
    w.append("    var scan_deferred: Bool")
    w.append("    var scan_n: Int")
    w.append("    var scan_events: List[String]")
    w.append("    var scan_panic: Bool")
    w.append("    var scan_has_expired: Bool")
    w.append("    var scan_expired_n: Int")
    w.append("    var scan_expired_events: List[String]")
    w.append("    var scan_expired_panic: Bool")
    w.append("")
    w.append("    def __init__(")
    w.append("        out self,")
    w.append("        idx: Int,")
    w.append("        var input_hex: String,")
    w.append("        var steps: List[W16Step],")
    w.append("        scan_deferred: Bool = False,")
    w.append("        scan_n: Int = 0,")
    w.append("        var scan_events: List[String] = List[String](),")
    w.append("        scan_panic: Bool = False,")
    w.append("        scan_has_expired: Bool = False,")
    w.append("        scan_expired_n: Int = 0,")
    w.append("        var scan_expired_events: List[String] = List[String](),")
    w.append("        scan_expired_panic: Bool = False,")
    w.append("    ):")
    w.append("        self.idx = idx")
    w.append("        self.input_hex = input_hex")
    w.append("        self.steps = steps^")
    w.append("        self.scan_deferred = scan_deferred")
    w.append("        self.scan_n = scan_n")
    w.append("        self.scan_events = scan_events^")
    w.append("        self.scan_panic = scan_panic")
    w.append("        self.scan_has_expired = scan_has_expired")
    w.append("        self.scan_expired_n = scan_expired_n")
    w.append("        self.scan_expired_events = scan_expired_events^")
    w.append("        self.scan_expired_panic = scan_expired_panic")
    w.append("")
    w.append("")
    w.append("struct W16ColorCase(Copyable, ImplicitlyCopyable, Movable):")
    w.append("    var name: String")
    w.append("    var typ: Int")
    w.append("    var has_color: Bool")
    w.append("    var r: Int")
    w.append("    var g: Int")
    w.append("    var b: Int")
    w.append("    var a: Int")
    w.append("    var is_dark: Bool")
    w.append("    var str: String")
    w.append("")
    w.append("    def __init__(")
    w.append("        out self,")
    w.append("        var name: String,")
    w.append("        typ: Int,")
    w.append("        has_color: Bool,")
    w.append("        r: Int,")
    w.append("        g: Int,")
    w.append("        b: Int,")
    w.append("        a: Int,")
    w.append("        is_dark: Bool,")
    w.append("        var str: String,")
    w.append("    ):")
    w.append("        self.name = name")
    w.append("        self.typ = typ")
    w.append("        self.has_color = has_color")
    w.append("        self.r = r")
    w.append("        self.g = g")
    w.append("        self.b = b")
    w.append("        self.a = a")
    w.append("        self.is_dark = is_dark")
    w.append("        self.str = str")
    w.append("")
    w.append("")
    w.append("struct W16ScanStep(Copyable, Movable):")
    w.append("    var op: Int")
    w.append("    var bytes_hex: String")
    w.append("    var n: Int")
    w.append("    var events: List[String]")
    w.append("    var buffered_hex: String")
    w.append("    var n_exceeded: Bool")
    w.append("")
    w.append("    def __init__(")
    w.append("        out self,")
    w.append("        op: Int,")
    w.append("        bytes_hex: String,")
    w.append("        n: Int,")
    w.append("        var events: List[String],")
    w.append("        buffered_hex: String,")
    w.append("        n_exceeded: Bool = False,")
    w.append("    ):")
    w.append("        self.op = op")
    w.append("        self.bytes_hex = bytes_hex")
    w.append("        self.n = n")
    w.append("        self.events = events^")
    w.append("        self.buffered_hex = buffered_hex")
    w.append("        self.n_exceeded = n_exceeded")
    w.append("")
    w.append("")
    w.append("def hex_to_bytes(s: String) raises -> List[UInt8]:")
    w.append('    """Decode a hex string (odd/trailing garbage ignored)."""')
    w.append("    var buf = List[UInt8]()")
    w.append("    var prev = -1")
    w.append("    for b in s.bytes():")
    w.append("        var c = Int(b)")
    w.append("        var v = -1")
    w.append("        if c >= 48 and c <= 57:")
    w.append("            v = c - 48")
    w.append("        elif c >= 97 and c <= 102:")
    w.append("            v = c - 97 + 10")
    w.append("        elif c >= 65 and c <= 70:")
    w.append("            v = c - 65 + 10")
    w.append("        if v < 0:")
    w.append("            continue")
    w.append("        if prev < 0:")
    w.append("            prev = v")
    w.append("        else:")
    w.append("            buf.append(UInt8(prev * 16 + v))")
    w.append("            prev = -1")
    w.append("    return buf^")
    w.append("")
    w.append("")
    comptime_note = "comptime W16_OP_FEED = 0"
    w.append("comptime W16_OP_FEED = 0")
    w.append("comptime W16_OP_TIMEOUT = 1")
    w.append("comptime W16_OP_EOF = 2")
    w.append("")
    w.append("")

    # replies.json cases 18..95 (the §4.9-owned rows).
    w.append("def w16_reply_cases() -> List[W16Case]:")
    w.append("    var cases = List[W16Case]()")
    for idx in range(18, len(replies["cases"])):
        emit_case(w, idx, replies["cases"][idx])
    w.append("    return cases^")
    w.append("")
    w.append("")

    # win32_input.json, all cases; case 25's scan needs Kitty CSI u (W1.4).
    w.append("def w16_win32_cases() -> List[W16Case]:")
    w.append("    var cases = List[W16Case]()")
    for idx, case in enumerate(win32["cases"]):
        emit_case(w, idx, case, defer_scan=(idx == 25))
    w.append("    return cases^")
    w.append("")
    w.append("")

    # event_methods.json colour rows (TERM-088), fixed nil behaviour.
    w.append("def w16_color_cases() -> List[W16ColorCase]:")
    w.append("    var cases = List[W16ColorCase]()")
    types = {
        "Foreground": 0, "Foreground-color": 0,
        "Background": 1, "BackgroundColor": 1,
        "Cursor": 2, "CursorColor": 2,
        "ForegroundColor": 0,
    }
    for c in methods["cases"]:
        ev = c["event"]
        t = ev.get("type")
        if t not in types:
            continue
        col = ev.get("color")
        if col is None:
            r = g = b = a = 0
            has = False
            dark = True
            s = ""
        else:
            has = True
            hx = col["rgba"].lstrip("#")
            r, g, b, a = (int(hx[i : i + 2], 16) for i in range(0, 8, 2))
            dark = ev.get("is_dark")
            if not isinstance(dark, bool):
                dark = True
            s = ev.get("string", "")
            if not isinstance(s, str):
                s = ""
        w.append("    _ = cases.append(")
        w.append("        W16ColorCase(")
        w.append(f"            name={moj(c['name'])},")
        w.append(f"            typ={types[t]},")
        w.append(f"            has_color={'True' if has else 'False'},")
        w.append(f"            r={r}, g={g}, b={b}, a={a},")
        w.append(f"            is_dark={'True' if dark else 'False'},")
        w.append(f"            str={moj(s)},")
        w.append("        )")
        w.append("    )")
    w.append("    return cases^")
    w.append("")
    w.append("")

    # split_reads.json cases 4, 6, 7, 23.
    wanted = {"CSI partial then timeout", "OSC split", "OSC unterminated then timeout", "win32 surrogate pair split"}
    w.append("def w16_scan_cases() -> List[List[W16ScanStep]]:")
    w.append("    var cases = List[List[W16ScanStep]]()")
    scan_i = 0
    for c in splits["cases"]:
        if c["name"] not in wanted:
            continue
        w.append(f"    var steps{scan_i} = List[W16ScanStep]()")
        for st in c["steps"]:
            op = {"feed": 0, "timeout": 1, "eof": 2}[st["op"]]
            bh = st["bytes"]["hex"] if "bytes" in st else ""
            w.append(f"    steps{scan_i}.append(")
            w.append("        W16ScanStep(")
            w.append(f"            op={op},")
            w.append(f"            bytes_hex={moj(bh)},")
            w.append(f"            n={st['n']},")
            evs = ", ".join(moj(event_str(e)) for e in st.get("events", []))
            w.append(f"            events=List[String]([{evs}])," if evs else "            events=List[String](),")
            w.append(f"            buffered_hex={moj(st['buffered']['hex'])},")
            w.append(f"            n_exceeded={'True' if 'n_exceeds_buffer' in st else 'False'},")
            w.append("        )")
            w.append("    )")
        w.append(f"    cases.append(steps{scan_i}^)")
        scan_i += 1
    w.append("    return cases^")
    w.append("")

    with open(OUT, "w") as f:
        f.write("\n".join(w) + "\n")
    print(f"wrote {OUT} ({len(w)} lines)")


if __name__ == "__main__":
    main()
