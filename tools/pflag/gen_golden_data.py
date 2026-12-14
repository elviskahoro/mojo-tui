#!/usr/bin/env python3
"""Generate the pflag golden data modules for tui tests (task W5.10).

Sources (decision D16: goldens generated from the pinned upstream Go
sources and committed under tests/goldens/pflag/; upstream pin
github.com/spf13/pflag@d77ebfaebd65f3d860d1351b6b4b01827e54e8e5):

  tests/goldens/pflag/gocompat/*.json   shared Go-stdlib tables (W5.10)
  tests/goldens/pflag/values/*.json     per-kind value semantics (W5.10)
  tests/goldens/pflag/errors/getters.json  typed getters (W5.10)

Outputs (regenerated in place, all checked in):

  tests/pflag_gocompat_data.mojo   data-driven tables for
                                   tests/test_w510_pflag_gocompat.mojo
  tests/pflag_values_data.mojo     data-driven tables for
                                   tests/test_w510_pflag_values.mojo

Every string is transported as hex (byte-exact, including invalid UTF-8)
and decoded by the test helper. The generator self-validates: it refuses
to emit a row whose shape it does not understand, so a golden format
change fails loudly instead of silently faking coverage.
"""

import json
import math
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GOLD = ROOT / "tests" / "goldens" / "pflag"
SEP = ""  # field separator inside joined lists
BLOCKED_KINDS = {"func", "boolfunc"}  # need storable callables (Mojo 1.2)

# The kindTables default each kind's sequential/slice_ops cases run with
# (goldens/gen/cmd/pflag/kindcases.go, `def` field; None = zero default).
TABLE_DEFAULTS = {
    "bool": None,
    "int": "7",
    "int8": "7",
    "int16": "7",
    "int32": "7",
    "int64": "7",
    "uint": "7",
    "uint8": "7",
    "uint16": "7",
    "uint32": "7",
    "uint64": "7",
    "float32": "2.5",
    "float64": "2.5",
    "string": "init",
    "count": None,
    "duration": "5s",
    "ip": "127.0.0.1",
    "ipMask": "255.255.0.0",
    "ipNet": "10.0.0.0/8",
    "bytesHex": "ff",
    "bytesBase64": "AQ==",
    "time": "2020-02-02T02:02:02Z",
    "boolSlice": "true",
    "intSlice": "1,2",
    "int32Slice": "1",
    "int64Slice": "1",
    "uintSlice": "1",
    "float32Slice": "1.5",
    "float64Slice": "1.5",
    "durationSlice": "1s",
    "ipSlice": "10.0.0.1",
    "ipNetSlice": "10.0.0.0/8",
    "stringSlice": "a,b",
    "stringArray": "a",
    "stringToString": "k=v",
    "stringToInt": "a=1",
    "stringToInt64": "a=1",
}


# FLG-232 (Deviation, 10-pflag §4.13): upstream's float-slice getters
# convert string() back through %f and lose every digit past the sixth
# decimal (1e-7 comes back as 0). The port's getters return the stored
# values exactly. The goldens keep upstream's getter column verbatim
# (D16), so the generator recomputes those cells from the row inputs:
# ParseFloat at the kind's bit width, Set respecting the changed flag
# (the first successful Set replaces the default, later Sets append),
# Append/Replace never touching it — the same state machine as
# goldens/gen/cmd/pflag/kindcases.go sliceOps/genValues.
FLOAT_SLICE_BITS = {"float32Slice": 32, "float64Slice": 64}


def _f32(v):
    """Round a Python float to float32 precision (exact float32 value)."""
    return struct.unpack("<f", struct.pack("<f", v))[0]


def _fs_parse(text, bits):
    """strconv.ParseFloat for the texts the slice tables hold on their
    success rows (inf/NaN/1e3/-0.5/... — both Go and Python accept these;
    error rows are never parsed, the state stays unchanged).
    """
    try:
        v = float(text)
    except ValueError:
        return None
    return _f32(v) if bits == 32 else v


def _fs_parse_list(text, bits):
    out = []
    for piece in text.split(","):
        v = _fs_parse(piece, bits)
        if v is None:
            raise SystemExit(f"FLG-232 simulation: unparseable {text!r}")
        out.append(v)
    return out


def _bits(v, bits):
    return struct.pack("<f", v) if bits == 32 else struct.pack("<d", v)


def go_format_float_g(v, bits):
    """Go strconv.FormatFloat(v, 'g', -1, bits) for the values the tables
    hold: shortest round-tripping digits, %e when the decimal exponent is
    < -4 or >= 6 (eprec 6 for shortest, strconv/ftoa.go), else %f;
    '+Inf'/'-Inf'/'NaN'/'-0' spelled exactly as Go does.
    """
    if math.isnan(v):
        return "NaN"
    if math.isinf(v):
        return "+Inf" if v > 0 else "-Inf"
    if bits == 32:
        v = _f32(v)
    if v == 0:
        return "-0" if math.copysign(1.0, v) < 0 else "0"
    for p in range(1, 18):
        s = f"{v:.{p}g}"
        if _bits(float(s), bits) == _bits(v, bits):
            break
    else:
        raise SystemExit(f"no shortest round-trip form for {v!r}")
    sign = ""
    if s.startswith("-"):
        sign, s = "-", s[1:]
    if "e" in s:
        mant, _, ex = s.partition("e")
        ex = int(ex)
    else:
        mant, ex = s, 0
    ip, _, fp = mant.partition(".")
    all_d = ip + fp
    nz = 0
    while nz < len(all_d) and all_d[nz] == "0":
        nz += 1
    digits = all_d[nz:]
    dp = len(ip) + ex - nz  # value = 0.<digits> x 10**dp
    exp = dp - 1
    if exp < -4 or exp >= 6:
        out = digits[0] + ("." + digits[1:] if len(digits) > 1 else "")
        out += "e" + ("+" if exp >= 0 else "-") + f"{abs(exp):02d}"
    elif dp <= 0:
        out = "0." + "0" * (-dp) + digits
    elif dp >= len(digits):
        out = digits + "0" * (dp - len(digits))
    else:
        out = digits[:dp] + "." + digits[dp:]
    return sign + out


def _fs_render(state, bits):
    return SEP.join(go_format_float_g(x, bits) for x in state)


def _fs_initial(kind):
    bits = FLOAT_SLICE_BITS[kind]
    td = TABLE_DEFAULTS[kind]
    return _fs_parse_list(td, bits) if td else []


def _fs_fixed_getters(kind, d):
    """Recompute every getter cell for a float-slice kind as the port's
    fixed FLG-232 expectation, self-checking the simulation against the
    golden wherever upstream's %f round-trip happened to be lossless.
    """
    bits = FLOAT_SLICE_BITS[kind]
    fixed = {}
    checked = 0

    def check(state, row, mine) -> None:
        nonlocal checked
        golden = render_getter(row.get("getter"))
        gv = (row.get("getter") or {}).get("value")
        if not isinstance(gv, list) or len(gv) != len(state):
            raise SystemExit(
                f"FLG-232 simulation state-size mismatch for {kind} "
                f"input {row.get('input') or row.get('op')!r}: "
                f"{len(state)} stored vs {len(gv) if isinstance(gv, list) else '?'} golden",
            )
        value = row.get("value") or ""
        buggy = (
            [] if value in ("", "[]") else [float(x) for x in value[1:-1].split(",")]
        )
        if len(buggy) == len(state) and all(
            _bits(a, bits) == _bits(b, bits) for a, b in zip(buggy, state, strict=False)
        ):
            # the golden round-trip kept every digit: the fixed getter
            # must agree byte for byte, or the simulation is wrong
            if mine != golden:
                raise SystemExit(
                    f"FLG-232 simulation mismatch for {kind}: "
                    f"fixed {mine!r} vs lossless golden {golden!r}",
                )
            checked += 1

    rows = []
    for r in d["defaults"]:
        text = r["default"]
        state = _fs_parse_list(text, bits) if text else []  # "" = empty collection
        mine = _fs_render(state, bits)
        check(state, r, mine)
        rows.append(mine)
    fixed["defaults"] = rows

    for section in ("fresh_value_set", "sequential_value_set"):
        rows = []
        # fresh_value_set: an independent Set on a fresh zero-default
        # value per row; sequential_value_set: one value carrying the
        # table default through every input in order.
        state = [] if section == "fresh_value_set" else _fs_initial(kind)
        changed = False
        for r in d[section]:
            if section == "fresh_value_set":
                state = (
                    _fs_parse_list(r["input"], bits) if r.get("error") is None else []
                )
            elif r.get("error") is None:
                parsed = _fs_parse_list(r["input"], bits)
                if not changed:
                    state, changed = parsed, True
                else:
                    state = state + parsed
            mine = _fs_render(state, bits)
            check(state, r, mine)
            rows.append(mine)
        fixed[section] = rows

    rows = []
    state = _fs_initial(kind)
    changed = False
    for r in d["slice_ops"]:
        arg = r.get("arg")
        if r.get("error") is None:
            if r["op"] == "append":
                state = [*state, _fs_parse(arg, bits)]
            elif r["op"] == "replace":
                state = [_fs_parse(x, bits) for x in arg]
            elif r["op"] == "set":
                parsed = _fs_parse_list(arg, bits)
                if not changed:
                    state, changed = parsed, True
                else:
                    state = state + parsed
        mine = _fs_render(state, bits)
        check(state, r, mine)
        rows.append(mine)
    fixed["slice_ops"] = rows
    print(
        f"  {kind}: FLG-232 fixed getters ({checked} rows self-checked "
        "against lossless golden round-trips)",
        file=sys.stderr,
    )
    return fixed


def hx(s):
    if s is None:
        return ""
    if isinstance(s, str):
        return s.encode("utf-8", "surrogatepass").hex()
    return bytes(s).hex()


def in_hex(r):
    """The row's true input bytes: Go's JSON encoder replaces invalid
    UTF-8 bytes with U+FFFD in `input`, so `input_hex` is authoritative
    wherever the generator emitted it.
    """
    if "input_hex" in r:
        return r["input_hex"]
    return hx(r["input"])


def hx_table(rows):
    r"""Hex-encode a whole table: fields joined by \\x1f, rows by \\x1e.

    Transporting each table as one string (decoded and split at runtime)
    keeps the generated module small enough for the Mojo JIT; thousands
    of separate string literals made compilation pathologically slow.
    """
    joined = "\x1e".join("\x1f".join(r) for r in rows)
    return hx(joined)


def emit_list_fn(name, rows, doc, out) -> None:
    out.append(f"def {name}() raises -> List[List[String]]:")
    out.append(f'    """{doc}"""')
    out.append('    return _parse_table("')
    out[-1] += hx_table(rows) + '")'
    out.append("")
    out.append("")


def render_getter(g):
    """Canonical text for a golden `getter` object (value or error)."""
    if g is None:
        return "#"
    if "error" in g and g["error"] is not None:
        return "#E:" + g["error"]
    v = g.get("value")
    return _render(v)


def _render(v):
    if v is None:
        return ""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, str):
        return v
    if isinstance(v, list):
        return SEP.join(_render(x) for x in v)
    if isinstance(v, dict):
        return SEP.join(f"{k}={_render(x)}" for k, x in sorted(v.items()))
    raise SystemExit(f"unrenderable getter value: {v!r}")


def gen_gocompat(out) -> None:
    q = json.load(open(GOLD / "gocompat/quote.json"))
    rows = [[in_hex(r), hx(r["quote"])] for r in q["quote"]]
    emit_list_fn(
        "quote_rows",
        rows,
        "strconv.Quote: (input_hex, expected_hex).",
        out,
    )
    rows = [[str(r["rune"]), hx(r["quote_rune"])] for r in q["quote_rune"]]
    emit_list_fn(
        "quote_rune_rows",
        rows,
        "strconv.QuoteRune: (rune decimal, expected_hex).",
        out,
    )

    sp = json.load(open(GOLD / "gocompat/strconv_parse.json"))
    FUNCS = [
        "ParseInt_0_8",
        "ParseInt_0_16",
        "ParseInt_0_32",
        "ParseInt_0_64",
        "ParseInt_10_64",
        "ParseUint_0_8",
        "ParseUint_0_16",
        "ParseUint_0_32",
        "ParseUint_0_64",
        "Atoi",
        "ParseBool",
        "ParseFloat_32",
        "ParseFloat_64",
    ]
    rows = []
    for r in sp:
        row = [in_hex(r)]
        for f in FUNCS:
            cell = r[f]
            row.append(hx(cell["value"]))
            row.append(hx(cell.get("error") or ""))
        rows.append(row)
    emit_list_fn(
        "strconv_rows",
        rows,
        "ParseInt/ParseUint/Atoi/ParseBool/ParseFloat: (input_hex, then "
        "per func in order " + ", ".join(FUNCS) + ": value_hex, err_hex).",
        out,
    )

    ff = json.load(open(GOLD / "gocompat/format_float.json"))
    rows = [
        [
            str(int(r["bits64"], 16)),
            str(int(r["bits32"], 16)),
            hx(r["g64"]),
            hx(r["g32"]),
            hx(r["f64"]),
            hx(r["f32"]),
        ]
        for r in ff
    ]
    emit_list_fn(
        "format_float_rows",
        rows,
        "FormatFloat: (bits64 decimal, bits32 decimal, g64, g32, f64, f32 as hex).",
        out,
    )

    du = json.load(open(GOLD / "gocompat/duration.json"))
    rows = [
        [
            in_hex(r),
            r.get("ns", "0"),
            hx(r.get("error") or ""),
            hx(r.get("string") or ""),
        ]
        for r in du["parse"]
    ]
    emit_list_fn(
        "duration_parse_rows",
        rows,
        "time.ParseDuration: (input_hex, ns decimal, err_hex, string_hex).",
        out,
    )
    rows = [[str(int(r["ns"])), hx(r["string"])] for r in du["string"]]
    emit_list_fn(
        "duration_string_rows",
        rows,
        "Duration.String: (ns decimal, expected_hex).",
        out,
    )

    cv = json.load(open(GOLD / "gocompat/csv.json"))
    rows = []
    for r in cv["read"]:
        rec1 = SEP.join(r["record"]) if r.get("record") is not None else "#"
        err1 = r["error"] or ""
        if r.get("second_error") is not None:
            has2 = "1"
            rec2 = (
                SEP.join(r["second_record"])
                if r.get("second_record") is not None
                else "#"
            )
            err2 = r["second_error"]
        else:
            has2 = "0"
            rec2 = ""
            err2 = ""
        rows.append([hx(r["input"]), hx(rec1), hx(err1), has2, hx(rec2), hx(err2)])
    emit_list_fn(
        "csv_read_rows",
        rows,
        "csv Reader: (input_hex, record1 joined, err1, has2, record2 joined, err2).",
        out,
    )
    rows = [[hx(SEP.join(r["record"])), hx(r["output"])] for r in cv["write"]]
    emit_list_fn(
        "csv_write_rows",
        rows,
        "csv Writer: (fields joined, output_hex).",
        out,
    )

    nt = json.load(open(GOLD / "gocompat/net.json"))
    rows = [
        [
            hx(r["input"]),
            "1" if r["ok"] else "0",
            "1" if r.get("is_v4") else "0",
            hx(r["string"]),
        ]
        for r in nt["parse_ip"]
    ]
    emit_list_fn(
        "net_ip_rows",
        rows,
        "net.ParseIP: (input_hex, ok, is_v4, string_hex).",
        out,
    )
    rows = []
    for r in nt["parse_cidr"]:
        if r.get("error"):
            rows.append([hx(r["input"]), "", "", "", "", "", hx(r["error"])])
        else:
            rows.append(
                [
                    hx(r["input"]),
                    hx(r["ip"]),
                    hx(r["net"]),
                    str(r["ones"]),
                    str(r["bits"]),
                    "1",
                    "",
                ],
            )
    emit_list_fn(
        "net_cidr_rows",
        rows,
        "net.ParseCIDR: (input_hex, ip, net, ones, bits, ok, err).",
        out,
    )
    rows = [
        [hx(r["input"]), "1" if r["ok"] else "0", hx(r.get("string") or "")]
        for r in nt["parse_ipv4_mask"]
    ]
    emit_list_fn(
        "net_mask_rows",
        rows,
        "pflag.ParseIPv4Mask: (input_hex, ok, string_hex).",
        out,
    )

    hb = json.load(open(GOLD / "gocompat/hex_base64.json"))
    rows = [
        [hx(r["input"]), hx(r.get("bytes_hex_upper") or ""), hx(r.get("error") or "")]
        for r in hb["hex_decode"]
    ]
    emit_list_fn(
        "hex_rows",
        rows,
        "hex.DecodeString: (input_hex, bytes upper hex, err).",
        out,
    )
    rows = [
        [
            hx(r["input"]),
            hx(r.get("decoded_hex") or ""),
            hx(r.get("reencoded") or ""),
            hx(r.get("error") or ""),
        ]
        for r in hb["base64_std_decode"]
    ]
    emit_list_fn(
        "b64_rows",
        rows,
        "base64 decode: (input_hex, decoded hex, reencoded, err).",
        out,
    )

    tp = json.load(open(GOLD / "gocompat/time_parse.json"))
    rows = [
        [
            hx(r["layout"]),
            hx(r["input"]),
            hx(r.get("error") or ""),
            hx(r.get("rfc3339nano") or ""),
            "1" if r.get("is_zero") else "0",
        ]
        for r in tp
    ]
    emit_list_fn(
        "time_parse_rows",
        rows,
        "time.Parse: (layout_hex, input_hex, err, rfc3339nano, is_zero).",
        out,
    )


def kind_fn(kind, section) -> str:
    return f"{kind.replace('_', '_')}_{section}"


def gen_values(out) -> None:
    kinds = sorted(
        p.stem for p in (GOLD / "values").glob("*.json") if p.stem not in BLOCKED_KINDS
    )
    for kind in kinds:
        d = json.load(open(GOLD / f"values/{kind}.json"))
        fixed = _fs_fixed_getters(kind, d) if kind in FLOAT_SLICE_BITS else None

        def getter_cell(section, i, r):
            if fixed is not None:
                return fixed[section][i]
            return render_getter(r.get("getter"))

        rows = []
        for i, r in enumerate(d["defaults"]):
            has_def = "0" if r["default"] is None else "1"
            rows.append(
                [
                    has_def,
                    hx(r["default"] or ""),
                    hx(r["def_value"]),
                    hx(r["no_opt_def_val"]),
                    hx(r["usage_line"]),
                    "1" if r["is_bool_flag"] else "0",
                    hx(getter_cell("defaults", i, r)),
                ],
            )
        emit_list_fn(
            kind_fn(kind, "defaults"),
            rows,
            f"{kind} defaults: (has_default, default, def_value, "
            "no_opt_def_val, usage_line, is_bool_flag, getter).",
            header + out if False else out,
        )
        td = TABLE_DEFAULTS.get(kind)
        emit_list_fn(
            kind_fn(kind, "table_default"),
            [["" if td is None else hx(td)]],
            f"{kind} table default: (default text as hex; empty = none).",
            out,
        )
        for section in ("fresh_value_set", "sequential_value_set"):
            rows = []
            for i, r in enumerate(d[section]):
                rows.append(
                    [
                        hx(r["input"]),
                        hx(r.get("error") or ""),
                        hx(r.get("value") or ""),
                        hx(getter_cell(section, i, r)),
                    ],
                )
            emit_list_fn(
                kind_fn(kind, section.replace("value_set", "sets")),
                rows,
                f"{kind} {section}: (input, err, value, getter).",
                out,
            )
        if "slice_ops" in d:
            rows = []
            for i, r in enumerate(d["slice_ops"]):
                arg = r.get("arg")
                if isinstance(arg, list):
                    arg_text = SEP.join(arg)
                else:
                    arg_text = "" if arg is None else str(arg)
                rows.append(
                    [
                        hx(r["op"]),
                        hx(arg_text),
                        hx(r.get("error") or ""),
                        hx(r.get("value") or ""),
                        hx(
                            SEP.join(r.get("get_slice") or ["#"])
                            if r.get("get_slice") is not None
                            else "#",
                        ),
                        hx(getter_cell("slice_ops", i, r)),
                    ],
                )
            emit_list_fn(
                kind_fn(kind, "slice_ops"),
                rows,
                f"{kind} slice ops: (op, arg, err, value, get_slice, getter).",
                out,
            )


HEADER = '''"""GENERATED FILE - do not edit by hand.

Golden expectations for the W5.10 pflag tests, embedded as Mojo source
because the Mojo test runner has no golden-file reader (the w03 width
suite set this precedent with tests/w03_corpus_data.mojo). Each table is
hex-encoded as a single string (fields \\x1f-joined, rows \\x1e-joined)
so the bytes travel exactly, including invalid UTF-8; the tests decode
with `_parse_table`.

Regenerate with `python3 tools/pflag/gen_golden_data.py gen` (the
generator self-validates every source row before emitting). Sources: the
committed D16 goldens under tests/goldens/pflag/, generated from
github.com/spf13/pflag@d77ebfaebd65f3d860d1351b6b4b01827e54e8e5.
"""

from std.collections import List
from std.memory import alloc, dealloc, Layout


def _hex_digit(c: String) -> Int:
    var b = Int(c.unsafe_ptr()[unsafe_offset=0])
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 97 + 10
    if b >= 65 and b <= 70:
        return b - 65 + 10
    return -1


def _hex_to_string(h: String) raises -> String:
    """Decode hex text into a String (byte-exact, no UTF-8 validation)."""
    var n = h.byte_length() // 2
    var a = alloc(Layout[UInt8](count=n))
    var p = a.unsafe_ptr()
    var i: Int = 0
    var ok = True
    while i < n:
        var hi = _hex_digit(String(h[byte=i * 2 : i * 2 + 1]))
        var lo = _hex_digit(String(h[byte=i * 2 + 1 : i * 2 + 2]))
        if hi < 0 or lo < 0:
            ok = False
            break
        p[unsafe_offset=i] = UInt8(hi * 16 + lo)
        i += 1
    var s = String(unsafe_from_utf8=Span[UInt8](unsafe_ptr=p, length=i))
    dealloc(a^)
    if not ok:
        raise Error("bad hex in generated table")
    return s


def _split_bytes(s: String, sep: Int) -> List[String]:
    var out = List[String]()
    var start: Int = 0
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == sep:
            var piece = String(s[byte=start:i])
            out.append(piece^)
            start = i + 1
        i += 1
    var last = String(s[byte=start:n])
    out.append(last^)
    return out^


def _parse_table(hex_text: String) raises -> List[List[String]]:
    """Decode a generated table into rows of fields."""
    var text = _hex_to_string(hex_text)
    var rows = List[List[String]]()
    for raw in _split_bytes(text, 0x1E):
        var fields = _split_bytes(raw, 0x1F)
        rows.append(fields^)
    return rows^

'''


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] != "gen":
        print("usage: gen_golden_data.py gen", file=sys.stderr)
        return 1
    gocompat = [HEADER]
    gen_gocompat(gocompat)
    (ROOT / "tests/pflag_gocompat_data.mojo").write_text(
        "\n".join(gocompat),
        encoding="utf-8",
    )
    values = [HEADER]
    gen_values(values)
    (ROOT / "tests/pflag_values_data.mojo").write_text(
        "\n".join(values),
        encoding="utf-8",
    )
    print("wrote tests/pflag_gocompat_data.mojo and tests/pflag_values_data.mojo")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
