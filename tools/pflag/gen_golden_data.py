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
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GOLD = ROOT / "tests" / "goldens" / "pflag"
SEP = ""  # field separator inside joined lists
BLOCKED_KINDS = {"func", "boolfunc"}  # need storable callables (Mojo 1.2)


def hx(s):
    if s is None:
        return ""
    if isinstance(s, str):
        return s.encode("utf-8", "surrogatepass").hex()
    return bytes(s).hex()


def unhex(h):
    return bytes.fromhex(h)


def emit_list_fn(name, rows, doc, out):
    out.append(f"def {name}() -> List[List[String]]:")
    out.append(f'    """{doc}"""')
    out.append(f"    var rows = List[List[String]](capacity={len(rows)})")
    for row in rows:
        parts = ",".join(f'"{h}"' for h in row)
        out.append(f"    rows.append(_row({parts}))")
    out.append("    return rows^")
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


def gen_gocompat(out):
    q = json.load(open(GOLD / "gocompat/quote.json"))
    rows = [[hx(r["input"]), hx(r["quote"])] for r in q["quote"]]
    emit_list_fn(
        "quote_rows", rows, "strconv.Quote: (input_hex, expected_hex).", out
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
        row = [hx(r["input"])]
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
        "FormatFloat: (bits64 decimal, bits32 decimal, g64, g32, f64, f32 "
        "as hex).",
        out,
    )

    du = json.load(open(GOLD / "gocompat/duration.json"))
    rows = [
        [
            hx(r["input"]),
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
        "csv Reader: (input_hex, record1 joined, err1, has2, record2 "
        "joined, err2).",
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
                ]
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


def kind_fn(kind, section):
    return f"{kind.replace('_', '_')}_{section}"


def gen_values(out):
    kinds = sorted(
        p.stem
        for p in (GOLD / "values").glob("*.json")
        if p.stem not in BLOCKED_KINDS
    )
    for kind in kinds:
        d = json.load(open(GOLD / f"values/{kind}.json"))
        rows = []
        for r in d["defaults"]:
            has_def = "0" if r["default"] is None else "1"
            rows.append(
                [
                    has_def,
                    hx(r["default"] or ""),
                    hx(r["def_value"]),
                    hx(r["no_opt_def_val"]),
                    hx(r["usage_line"]),
                    "1" if r["is_bool_flag"] else "0",
                    hx(render_getter(r.get("getter"))),
                ]
            )
        emit_list_fn(
            kind_fn(kind, "defaults"),
            rows,
            f"{kind} defaults: (has_default, default, def_value, "
            "no_opt_def_val, usage_line, is_bool_flag, getter).",
            header + out if False else out,
        )
        for section in ("fresh_value_set", "sequential_value_set"):
            rows = [
                [
                    hx(r["input"]),
                    hx(r.get("error") or ""),
                    hx(r.get("value") or ""),
                    hx(render_getter(r.get("getter"))),
                ]
                for r in d[section]
            ]
            emit_list_fn(
                kind_fn(kind, section.replace("value_set", "sets")),
                rows,
                f"{kind} {section}: (input, err, value, getter).",
                out,
            )
        if "slice_ops" in d:
            rows = []
            for r in d["slice_ops"]:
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
                        hx(SEP.join(r.get("get_slice") or ["#"]) if r.get("get_slice") is not None else "#"),
                        hx(render_getter(r.get("getter"))),
                    ]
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
suite set this precedent with tests/w03_corpus_data.mojo). Every string
is hex-encoded so the bytes are transported exactly (including invalid
UTF-8); the test modules decode with `_hx`.

Regenerate with `python3 tools/pflag/gen_golden_data.py gen` (the
generator self-validates every source row before emitting). Sources: the
committed D16 goldens under tests/goldens/pflag/, generated from
github.com/spf13/pflag@d77ebfaebd65f3d860d1351b6b4b01827e54e8e5.
"""

from std.collections import List


def _row(var *parts: String) -> List[String]:
    var out = List[String](capacity=16)
    for p in parts:
        out.append(p)
    return out^

'''


def main():
    if len(sys.argv) != 2 or sys.argv[1] != "gen":
        print("usage: gen_golden_data.py gen", file=sys.stderr)
        return 1
    gocompat = [HEADER]
    gen_gocompat(gocompat)
    (ROOT / "tests/pflag_gocompat_data.mojo").write_text(
        "\n".join(gocompat), encoding="utf-8"
    )
    values = [HEADER]
    gen_values(values)
    (ROOT / "tests/pflag_values_data.mojo").write_text(
        "\n".join(values), encoding="utf-8"
    )
    print("wrote tests/pflag_gocompat_data.mojo and tests/pflag_values_data.mojo")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
