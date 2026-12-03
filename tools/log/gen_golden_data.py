#!/usr/bin/env python3
"""Embed tests/goldens/log/{record,styles,profiles,sublogger} into
tests/log_golden_data.mojo (the Mojo test runner has no JSON/file reader
that handles raw bytes portably). Run: python3 -I tools/log/gen_golden_data.py
"""
import os, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
G = os.path.join(ROOT, "tests", "goldens", "log")
AREAS = ["record", "styles", "profiles", "sublogger"]


def lit(b):
    s = b.decode("utf-8")
    out = []
    for ch in s:
        o = ord(ch)
        if ch == "\\": out.append("\\\\")
        elif ch == '"': out.append('\\"')
        elif ch == "\n": out.append("\\n")
        elif ch == "\t": out.append("\\t")
        elif ch == "\r": out.append("\\r")
        elif o < 0x20 or o == 0x7F: out.append("\\x%02x" % o)
        else: out.append(ch)
    return '"' + "".join(out) + '"'


lines = ['"""GENERATED FILE - do not edit by hand.',
         '',
         'Golden outputs for the tui.log tests (tests/goldens/log, upstream',
         'charmbracelet/log@394fd9b, decision D16). Regenerate with',
         '`python3 -I tools/log/gen_golden_data.py`."""',
         '',
         'from std.collections import List',
         '']
skipped = []
for area in AREAS:
    lines.append("def goldens_%s() -> List[String]:" % area)
    lines.append("    var o = List[String]()")
    base = os.path.join(G, area)
    for case in sorted(os.listdir(base)):
        d = os.path.join(base, case)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if not f.endswith(".golden"):
                continue
            raw = open(os.path.join(d, f), "rb").read()
            try:
                v = lit(raw)
            except UnicodeDecodeError:
                skipped.append(area + "/" + case + "/" + f)
                continue
            key = "%s/%s/%s" % (area, case, f[: -len(".golden")])
            lines.append("    o.append(%s)" % lit(key.encode()))
            lines.append("    o.append(%s)" % v)
    lines.append("    return o^")
    lines.append("")
open(os.path.join(ROOT, "tests", "log_golden_data.mojo"), "w").write("\n".join(lines))
print("skipped (not valid UTF-8):", skipped)
