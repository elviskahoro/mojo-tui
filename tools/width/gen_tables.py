#!/usr/bin/env python3
"""Generate Mojo Unicode width/segmentation tables for tui (task W0.3, D5).

Sources (all Unicode 17.0.0, checked in under tools/width/data/17.0.0/):
  EastAsianWidth.txt          East Asian Width property
  emoji/emoji-data.txt        Extended_Pictographic, Emoji_Presentation
  extracted/DerivedGeneralCategory.txt   Mn/Me/Cf/Zl/Zp
  auxiliary/GraphemeBreakProperty.txt    UAX #29 break properties
  DerivedCoreProperties.txt   InCB=Consonant/Linker/Extend (GB9c)
  auxiliary/GraphemeBreakTest.txt        official segmentation tests

Reference semantics (what the tables must reproduce, see
docs/decisions/D5-width-tables.md):
  grapheme cluster width : charmbracelet/x/ansi v0.11.9 StringWidth, whose
      cluster widths come from displaywidth v0.11.0 graphemeWidth
      (trie generated from UCD 17.0.0 + Go stdlib categories).
  wcwidth (per rune)     : x/ansi StringWidthWc -> wcRuneWidth, i.e. C0/C1/DEL
      control handling + Go stdlib Mn/Me/Cf + go-runewidth v0.0.27 tables
      (zerowidth = EAW "combining" heuristic + hardcoded nonprint;
      doublewidth = EAW W/F; StrictEmojiNeutral, EastAsianWidth=false).
  segmentation           : clipperhouse/uax29 v2.7.0 graphemes (UAX #29 with
      GB9c), trie generated from UCD 17.0.0.

Outputs (regenerated in place, all checked in):
  src/term/width_tables.mojo      merged range tables for both width methods
  src/term/grapheme_tables.mojo   merged UAX #29 property masks
  tests/w03_corpus_data.mojo      corpus + x/ansi goldens for the Mojo test

Modes:
  gen_tables.py gen               regenerate + self-validate (default)
  gen_tables.py check-dump TSV    compare classification with the Go dump
                                  produced by tools/width/goldens (dump mode);
                                  prints a per-codepoint delta report
"""

from __future__ import annotations

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
DATA = HERE / "data" / "17.0.0"

MAX_CP = 0x10FFFF

# ---------------------------------------------------------------------------
# UCD parsing


def parse_range_file(path: Path, fields: int = 1):
    """Yield (lo, hi, [field0, field1...]) for each data line."""
    out = []
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split(";")]
        if len(parts) < fields + 1:
            continue
        rng = parts[0]
        if ".." in rng:
            lo_s, hi_s = rng.split("..")
        else:
            lo_s = hi_s = rng
        out.append((int(lo_s, 16), int(hi_s, 16), parts[1 : fields + 1]))
    return out


def parse_eaw():
    """EastAsianWidth: (lo, hi, prop, full_line) — full_line kept for the
    go-runewidth 'combining' heuristic, which greps the raw line text.
    """
    out = []
    for raw in (DATA / "EastAsianWidth.txt").read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split(";")]
        rng = parts[0]
        if ".." in rng:
            lo_s, hi_s = rng.split("..")
        else:
            lo_s = hi_s = rng
        out.append((int(lo_s, 16), int(hi_s, 16), parts[1], raw))
    return out


def parse_property_map(entries, value_index=0):
    """Range list -> {codepoint: value}; entries are (lo, hi, v...) tuples."""
    m = {}
    for entry in entries:
        lo, hi = entry[0], entry[1]
        v = entry[2 + value_index]
        if isinstance(v, list):
            v = v[value_index]
        for cp in range(lo, hi + 1):
            m[cp] = v
    return m


# ---------------------------------------------------------------------------
# Table construction


def build_width_classes():
    """Per-rune classifications.

    grapheme_cls[r] in {0,1,2,3}: 0 zero, 1 default, 2 wide, 3 ambiguous
      (displaywidth trie semantics, priority zero > wide > ambiguous)
    wc_cls[r] in {0,1,2}: x/ansi wcRuneWidth semantics for r >= 0x300
      (code handles r < 0x300: 0 for 0x7F..0x9F/0xAD, else 1).
    """
    eaw = {}
    for lo, hi, prop, _raw in parse_eaw():
        for cp in range(lo, hi + 1):
            eaw[cp] = prop
    emoji_entries = parse_range_file(DATA / "emoji-data.txt")
    gc_entries = parse_range_file(DATA / "DerivedGeneralCategory.txt", 1)

    ext_pict = set()
    emoji_pres = set()
    for lo, hi, fields in emoji_entries:
        prop = fields[0]
        for cp in range(lo, hi + 1):
            if prop == "Extended_Pictographic":
                ext_pict.add(cp)
            elif prop == "Emoji_Presentation":
                emoji_pres.add(cp)

    cat = {}
    for lo, hi, fields in gc_entries:
        for cp in range(lo, hi + 1):
            cat[cp] = fields[0]

    # go-runewidth v0.0.27 'combining' heuristic over raw EAW lines
    rw_combining = set()
    for lo, hi, _prop, raw in parse_eaw():
        if (
            "COMBINING" in raw
            or "# Mn" in raw
            or "# Me" in raw
            or "VARIATION SELECTOR" in raw
        ):
            rw_combining.update(range(lo, hi + 1))

    # go-runewidth hardcoded nonprint table (only parts >= 0x300 matter here)
    rw_nonprint = {
        0x070F,
        *range(0x180B, 0x180F),
        *range(0x200B, 0x2010),
        *range(0x2028, 0x202F),
        *range(0x206A, 0x2070),
        *range(0xD800, 0xE000),
        0xFEFF,
        *range(0xFFF9, 0xFFFC),
        0xFFFE,
        0xFFFF,
    }

    grapheme_cls = {}
    wc_cls = {}
    for cp in range(MAX_CP + 1):
        c = cat.get(cp)
        # --- grapheme (displaywidth buildPropertyBitmap priority) ---
        if (
            c in ("Mn", "Me")
            or 0x80 <= cp <= 0x9F
            or c in ("Cf", "Zl", "Zp")
            or cp in (0xFFFE, 0xFFFF)
        ):
            g = 0
        elif 0x1F1E6 <= cp <= 0x1F1FF:
            g = 2
        elif cp in ext_pict and cp in emoji_pres:
            g = 2
        elif eaw.get(cp) in ("F", "W"):
            g = 2
        elif eaw.get(cp) == "A":
            g = 3
        else:
            g = 1
        grapheme_cls[cp] = g
        # --- wcwidth (x/ansi wcRuneWidth) ---
        if cp < 0x20 or 0x7F <= cp <= 0x9F or cp == 0xAD:
            w = 0
        elif cp < 0x300:
            w = 1
        elif c in ("Mn", "Me", "Cf") or cp in rw_combining or cp in rw_nonprint:
            w = 0
        elif eaw.get(cp) in ("F", "W"):
            w = 2
        else:
            w = 1
        wc_cls[cp] = w
    return grapheme_cls, wc_cls


# UAX #29 property bits, ordered like uax29 v2.7.0 graphemes/trie.go
BIT_CR, BIT_CONTROL, BIT_EXTEND, BIT_EXTPICT = 1, 2, 4, 8
BIT_INCB_CONS, BIT_INCB_EXT, BIT_INCB_LINK = 16, 32, 64
BIT_L, BIT_LF, BIT_LV, BIT_LVT, BIT_PREPEND = 128, 256, 512, 1024, 2048
BIT_RI, BIT_SPACINGMARK, BIT_T, BIT_V, BIT_ZWJ = 4096, 8192, 16384, 32768, 65536


def build_break_masks():
    gbp = parse_property_map(parse_range_file(DATA / "GraphemeBreakProperty.txt"))
    # Extended_Pictographic from emoji-data
    ext_pict = set()
    for lo, hi, fields in parse_range_file(DATA / "emoji-data.txt"):
        if fields[0] == "Extended_Pictographic":
            ext_pict.update(range(lo, hi + 1))
    # InCB values from DerivedCoreProperties ("cp ; InCB; Value")
    incb = {}
    for raw in (
        (DATA / "DerivedCoreProperties.txt").read_text(encoding="utf-8").splitlines()
    ):
        line = raw.split("#", 1)[0].strip()
        if not line or "InCB" not in line:
            continue
        parts = [p.strip() for p in line.split(";")]
        if len(parts) < 3 or parts[1] != "InCB":
            continue
        rng = parts[0]
        lo_s, hi_s = ([*rng.split(".."), None])[:2] if ".." in rng else (rng, rng)
        lo, hi = int(lo_s, 16), int(hi_s, 16)
        for cp in range(lo, hi + 1):
            incb[cp] = parts[2]

    prop_bits = {
        "CR": BIT_CR,
        "LF": BIT_LF,
        "Control": BIT_CONTROL,
        "Extend": BIT_EXTEND,
        "L": BIT_L,
        "LV": BIT_LV,
        "LVT": BIT_LVT,
        "Prepend": BIT_PREPEND,
        "Regional_Indicator": BIT_RI,
        "SpacingMark": BIT_SPACINGMARK,
        "T": BIT_T,
        "V": BIT_V,
        "ZWJ": BIT_ZWJ,
    }
    masks = {}
    for cp in range(MAX_CP + 1):
        m = 0
        p = gbp.get(cp)
        if p in prop_bits:
            m |= prop_bits[p]
        if cp in ext_pict:
            m |= BIT_EXTPICT
        v = incb.get(cp)
        if v == "Consonant":
            m |= BIT_INCB_CONS
        elif v == "Linker":
            m |= BIT_INCB_LINK
        elif v == "Extend":
            m |= BIT_INCB_EXT
        masks[cp] = m
    return masks


def merge_ranges(classification):
    """{cp: value} -> sorted [(lo, hi, value)] with equal neighbors merged."""
    ranges = []
    for cp in sorted(classification):
        v = classification[cp]
        if ranges and ranges[-1][2] == v and ranges[-1][1] == cp - 1:
            ranges[-1][1] = cp
        else:
            ranges.append([cp, cp, v])
    return [tuple(r) for r in ranges]


# ---------------------------------------------------------------------------
# Python reference implementation (mirror of the Mojo code; validated against
# the official UAX #29 test file and the x/ansi corpus goldens before the
# tables are emitted, so the Mojo port only has to be a faithful translation).


def decode_rune(buf, i):
    """UTF-8 decode of buf[i:] -> (rune, size); invalid -> (0xFFFD, size)."""
    b0 = buf[i]
    if b0 < 0x80:
        return b0, 1
    if 0xC2 <= b0 <= 0xDF:
        need, cp = 1, b0 & 0x1F
    elif 0xE0 <= b0 <= 0xEF:
        need, cp = 2, b0 & 0x0F
    elif 0xF0 <= b0 <= 0xF4:
        need, cp = 3, b0 & 0x07
    else:
        return 0xFFFD, 1
    if i + need >= len(buf) + 1 and i + 1 + need > len(buf):
        return 0xFFFD, 1
    for k in range(1, need + 1):
        if i + k >= len(buf):
            return 0xFFFD, 1
        b = buf[i + k]
        if not 0x80 <= b <= 0xBF:
            return 0xFFFD, 1
        cp = (cp << 6) | (b & 0x3F)
    return cp, 1 + need


class WidthRef:
    def __init__(self) -> None:
        self.grapheme_cls, self.wc_cls = build_width_classes()
        self.masks = build_break_masks()

    # -- width classification --
    def grapheme_class(self, r):
        return self.grapheme_cls.get(r, 1)

    def wc_class(self, r):
        if r < 0x20:
            return 0
        if 0x7F <= r <= 0x9F or r == 0xAD:
            return 0
        if r < 0x300:
            return 1
        return self.wc_cls.get(r, 1)

    # -- segmentation (port of uax29 v2.7.0 graphemes/splitfunc.go) --
    def next_cluster_len(self, buf, i):
        n = len(buf)
        r, w = decode_rune(buf, i)
        current = self.masks.get(r, 0)
        pos = i + w
        last_ex_ignore = 0
        last_last_ex_ignore = 0
        ri_count = 0
        incb = 0  # 0 none, 1 consonant, 2 linker
        while True:
            if pos == n:
                break
            last = current
            if not last & BIT_EXTEND:
                last_last_ex_ignore = last_ex_ignore
                last_ex_ignore = last
            if last & (BIT_INCB_CONS | BIT_INCB_LINK | BIT_INCB_EXT):
                if last & BIT_INCB_CONS:
                    if incb != 2:
                        incb = 1
                elif last & BIT_INCB_LINK and incb >= 1:
                    incb = 2
            else:
                incb = 0
            r, w = decode_rune(buf, pos)
            current = self.masks.get(r, 0)
            if current | last == 0:
                break
            if current & BIT_LF and last & BIT_CR:
                pos += w
                continue
            if (current | last) & (BIT_CONTROL | BIT_CR | BIT_LF):
                break
            if current & (BIT_L | BIT_V | BIT_LV | BIT_LVT) and last & BIT_L:
                pos += w
                continue
            if current & (BIT_V | BIT_T) and last & (BIT_LV | BIT_V):
                pos += w
                continue
            if current & BIT_T and last & (BIT_LVT | BIT_T):
                pos += w
                continue
            if current & (BIT_EXTEND | BIT_ZWJ):
                pos += w
                continue
            if current & BIT_SPACINGMARK:
                pos += w
                continue
            if last & BIT_PREPEND:
                pos += w
                continue
            if incb == 2 and current & BIT_INCB_CONS:
                incb = 1
                pos += w
                continue
            if (
                current & BIT_EXTPICT
                and last & BIT_ZWJ
                and last_last_ex_ignore & BIT_EXTPICT
            ):
                pos += w
                continue
            if (current & last) & BIT_RI:
                ri_count += 1
                if ri_count % 2 == 1:
                    pos += w
                    continue
            break
        return pos - i

    # -- cluster width (port of displaywidth graphemeWidth) --
    def cluster_width(self, buf, start, clen, east_asian=False):
        if clen == 0:
            return 0
        if clen == 1:
            b = buf[start]
            return 0 if b <= 0x1F or b == 0x7F else 1
        if buf[start] <= 0x1F:
            return 0
        r, sz = decode_rune(buf, start)
        cls = self.grapheme_class(r)
        if cls != 2 and clen >= sz + 3:
            if buf[start + sz : start + sz + 3] == b"\xef\xb8\x8f":
                cls = 2
        if east_asian and cls == 3:
            cls = 2
        return (0, 1, 2, 1)[cls]

    def wc_rune_width(self, r):
        return self.wc_class(r)

    # -- ANSI escape skipping (subset of the x/ansi parser sufficient for
    #    corpus sequences: ESC- sequences, CSI, OSC, DCS/SOS/PM/APC) --
    def skip_escape(self, buf, i):
        n = len(buf)
        if i + 1 >= n:
            return i + 1
        c = buf[i + 1]
        if c == 0x5B:  # CSI
            j = i + 2
            while j < n:
                b = buf[j]
                if 0x40 <= b <= 0x7E:
                    return j + 1
                j += 1
            return n
        if c == 0x5D:  # OSC ... BEL | ESC \
            j = i + 2
            while j < n:
                b = buf[j]
                if b == 0x07:
                    return j + 1
                if b == 0x1B and j + 1 < n and buf[j + 1] == 0x5C:
                    return j + 2
                j += 1
            return n
        if c in (0x50, 0x58, 0x5E, 0x5F):  # DCS/SOS/PM/APC ... ESC \
            j = i + 2
            while j + 1 < n:
                if buf[j] == 0x1B and buf[j + 1] == 0x5C:
                    return j + 2
                j += 1
            return n
        return i + 2  # two-character escape

    def string_widths(self, s, east_asian=False):
        buf = s.encode("utf-8") if isinstance(s, str) else bytes(s)
        n = len(buf)
        g = 0
        wc = 0
        i = 0
        while i < n:
            b = buf[i]
            if b == 0x1B:
                i = self.skip_escape(buf, i)
                continue
            if b < 0x20 or b == 0x7F:
                i += 1
                continue
            if b < 0x80:
                # Printable ASCII. It can still head a cluster (VS16, keycap,
                # combining marks), which only happens when the next byte is
                # non-ASCII; otherwise it is a standalone 1-cell cluster.
                if i + 1 < n and buf[i + 1] >= 0x80:
                    clen = self.next_cluster_len(buf, i)
                    g += self.cluster_width(buf, i, clen, east_asian)
                    j = i
                    while j < i + clen:
                        r, sz = decode_rune(buf, j)
                        wc += self.wc_rune_width(r)
                        j += sz
                    i += clen
                else:
                    g += 1
                    wc += 1
                    i += 1
                continue
            # multi-byte: cluster for the grapheme method; the wc method
            # sums every rune inside the cluster (segmentation is irrelevant
            # to the total, mirroring x/ansi's WcWidth fast path)
            clen = self.next_cluster_len(buf, i)
            g += self.cluster_width(buf, i, clen, east_asian)
            j = i
            while j < i + clen:
                r, sz = decode_rune(buf, j)
                wc += self.wc_rune_width(r)
                j += sz
            i += clen
        return g, wc


# ---------------------------------------------------------------------------
# Validation


def validate_grapheme_break_test(ref):
    path = DATA / "GraphemeBreakTest.txt"
    tested = 0
    failures = 0
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        # format: '÷ x × x ... ÷' — symbols separate codepoints
        cps = []
        boundaries = [0]
        k = 1
        pos = 0
        while k < len(parts):
            tok = parts[k]
            if tok == "÷":
                boundaries.append(pos)
            elif tok != "×":
                cps.append(int(tok, 16))
                pos += 1
            k += 1
        buf = b""
        for cp in cps:
            buf += chr(cp).encode("utf-8")
        # compute byte boundaries with the reference segmenter
        got = [0]
        i = 0
        while i < len(buf):
            clen = ref.next_cluster_len(buf, i)
            i += clen
            got.append(i)
        # convert expected codepoint indices to byte indices
        exp = []
        for b in boundaries:
            if b == 0 or b == len(cps):
                exp.append(sum(len(chr(cp).encode("utf-8")) for cp in cps[:b]))
            else:
                exp.append(sum(len(chr(cp).encode("utf-8")) for cp in cps[:b]))
        exp = sorted(set(exp))
        tested += 1
        if got != exp:
            failures += 1
            if failures <= 5:
                print(f"  GraphemeBreakTest mismatch: {line}")
                print(f"    expected {exp} got {got}")
    return tested, failures


def validate_corpus(ref, corpus_path, goldens_path):
    goldens = {}
    for raw in goldens_path.read_text(encoding="utf-8").splitlines():
        if not raw:
            continue
        label, g, w = raw.split("\t")
        goldens[label] = (int(g), int(w))
    tested = 0
    failures = 0
    for raw in corpus_path.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].rstrip("\n")
        if not line.strip():
            continue
        label, _, cps_s = raw.partition("\t")
        cps = [int(t, 16) for t in cps_s.split()] if cps_s.strip() else []
        s = "".join(chr(cp) for cp in cps)
        got = ref.string_widths(s)
        exp = goldens.get(label)
        tested += 1
        if exp is None:
            failures += 1
            print(f"  corpus label {label!r} missing from goldens")
        elif got != exp:
            failures += 1
            print(f"  corpus mismatch {label!r}: expected {exp} got {got}")
    return tested, failures


# ---------------------------------------------------------------------------
# Mojo emission


def table_data_string(ranges):
    """Encode (lo, hi, v) triples as a space/newline separated decimal string."""
    flat = []
    for lo, hi, v in ranges:
        flat.extend((lo, hi, v))
    lines = []
    for i in range(0, len(flat), 12):
        lines.append(" ".join(str(v) for v in flat[i : i + 12]))
    return "\n".join(lines), len(flat)


PARSER_MOJO = '''def _table(data: String, count: Int) -> List[Int]:
    """Parse whitespace-separated decimal triples into a flat List[Int]."""
    var t = List[Int](capacity=count)
    var cur = 0
    var have = False
    for ch in data.codepoints():
        var c = Int(ch)
        if c == 32 or c == 10:
            if have:
                t.append(cur)
                cur = 0
                have = False
        elif c >= 48 and c <= 57:
            cur = cur * 10 + (c - 48)
            have = True
    if have:
        t.append(cur)
    return t^
'''


def gen_unicode_tables(ranges_grapheme, ranges_wc, ranges_mask) -> str:
    g_data, g_n = table_data_string(ranges_grapheme)
    w_data, w_n = table_data_string(ranges_wc)
    m_data, m_n = table_data_string(ranges_mask)
    g_data = g_data.replace("\n", "\\n")
    w_data = w_data.replace("\n", "\\n")
    m_data = m_data.replace("\n", "\\n")
    bits = "# Break-property bit constants (values mirror uax29 v2.7.0 trie.go).\n"
    for bit, name in BIT_NAMES:
        bits += f"comptime GBP_{name} = {bit}\n"
    return f'''"""GENERATED FILE — do not edit by hand.

Unicode 17.0.0 tables for tui.term.width (task W0.3, decision D5).
Regenerate with `python3 tools/width/gen_tables.py gen` (sources checked in
under tools/width/data/17.0.0/). The range data is encoded as decimal
strings (one literal per table; the Mojo compiler lowers huge list literals
slowly) and parsed once per WidthTables construction. Semantics mirror the
pinned upstream stack (x/ansi v0.11.9 / displaywidth v0.11.0 / uax29 v2.7.0
/ go-runewidth v0.0.27); see docs/decisions/D5-width-tables.md for
provenance and the 76-codepoint deviation list.

grapheme_class ranges: 0 = zero width, 1 = default (narrow), 2 = wide,
    3 = East Asian ambiguous (1 cell unless east_asian mode).
wc_class ranges (codepoints >= 0x300 only): 0 = zero, 1 = one, 2 = two;
    the C0/C1/DEL and < 0x300 fast paths live in src/term/width.mojo.
grapheme_break ranges: UAX #29 property masks (GB1-GB13 + GB9c).
"""

{bits}

{PARSER_MOJO}

def grapheme_class_ranges() -> List[Int]:
    # {len(ranges_grapheme)} merged classification ranges ({g_n} ints)
    return _table(
        "{g_data}",
        {g_n},
    )


def wc_class_ranges() -> List[Int]:
    # {len(ranges_wc)} merged wcwidth ranges, codepoints >= 0x300 ({w_n} ints)
    return _table(
        "{w_data}",
        {w_n},
    )


def grapheme_break_ranges() -> List[Int]:
    # {len(ranges_mask)} merged break-property mask ranges ({m_n} ints)
    return _table(
        "{m_data}",
        {m_n},
    )
'''


BIT_NAMES = [
    (BIT_CR, "CR"),
    (BIT_CONTROL, "CONTROL"),
    (BIT_EXTEND, "EXTEND"),
    (BIT_EXTPICT, "EXTPICT"),
    (BIT_INCB_CONS, "INCB_CONSONANT"),
    (BIT_INCB_EXT, "INCB_EXTEND"),
    (BIT_INCB_LINK, "INCB_LINKER"),
    (BIT_L, "L"),
    (BIT_LF, "LF"),
    (BIT_LV, "LV"),
    (BIT_LVT, "LVT"),
    (BIT_PREPEND, "PREPEND"),
    (BIT_RI, "REGIONAL_INDICATOR"),
    (BIT_SPACINGMARK, "SPACINGMARK"),
    (BIT_T, "T"),
    (BIT_V, "V"),
    (BIT_ZWJ, "ZWJ"),
]


def escape_mojo_string(s):
    out = []
    for ch in s:
        cp = ord(ch)
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif cp < 0x20 or cp == 0x7F:
            out.append(f"\\u{cp:04x}")
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def gen_corpus_data(corpus_path, goldens_path):
    goldens = {}
    for raw in goldens_path.read_text(encoding="utf-8").splitlines():
        if raw:
            label, g, w = raw.split("\t")
            goldens[label] = (int(g), int(w))
    entries = []
    for raw in corpus_path.read_text(encoding="utf-8").splitlines():
        if not raw or raw.startswith("#"):
            continue
        label, _, cps_s = raw.partition("\t")
        cps = [int(t, 16) for t in cps_s.split()] if cps_s.strip() else []
        s = "".join(chr(cp) for cp in cps)
        g, w = goldens[label]
        entries.append((label, s, g, w))
    header = '''"""GENERATED FILE — do not edit by hand.

Corpus + goldens for tests/test_w03_width_tables.mojo (task W0.3, D5).
Source of truth: testdata/golden/width/corpus.tsv (strings) and
testdata/golden/width/goldens.tsv (widths generated from the pinned
charmbracelet/x/ansi v0.11.9 by tools/width/goldens). Regenerate with
`python3 tools/width/gen_tables.py gen`.
"""

'''
    lines = [header]
    lines.append(
        "struct CorpusEntry:\n"
        "    var label: String\n"
        "    var text: String\n"
        "    var grapheme_width: Int\n"
        "    var wc_width: Int\n\n"
        "    def __init__(\n"
        "        out self, label: String, text: String, g: Int, w: Int\n"
        "    ):\n"
        "        self.label = label\n"
        "        self.text = text\n"
        "        self.grapheme_width = g\n"
        "        self.wc_width = w\n",
    )
    lines.append("\n")
    lines.append(
        f"def corpus_entries() -> List[CorpusEntry]:\n"
        f"    # {len(entries)} entries\n"
        f"    var entries = List[CorpusEntry](capacity={len(entries)})\n",
    )
    for label, s, g, w in entries:
        lines.append(
            f"    entries.append(CorpusEntry({escape_mojo_string(label)}, "
            f"{escape_mojo_string(s)}, {g}, {w}))\n",
        )
    lines.append("    return entries^\n")

    # Official UAX #29 GraphemeBreakTest-17.0.0.txt cases: texts as escaped
    # literals (cheap to compile) plus one data string whose lines carry
    # <ncps> <b1> ... <bM> (codepoint indices at cluster boundaries, always
    # including 0 and ncps).
    break_texts = []
    break_bounds = []
    for raw in (
        (DATA / "GraphemeBreakTest.txt").read_text(encoding="utf-8").splitlines()
    ):
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        cps = []
        bounds = []
        k = 1
        pos = 0
        while k < len(parts):
            tok = parts[k]
            if tok == "\u00f7":
                bounds.append(pos)
            elif tok != "\u00d7":
                cps.append(int(tok, 16))
                pos += 1
            k += 1
        if not cps:
            continue
        bounds_all = sorted(set([0, *bounds]))
        s = "".join(chr(c) for c in cps)
        break_texts.append(escape_mojo_string(s))
        fields = [str(len(cps))] + [str(b) for b in bounds_all]
        break_bounds.append(" ".join(fields))

    lines.append(
        "\n\ndef break_case_texts() -> List[String]:\n"
        f"    # {len(break_texts)} GraphemeBreakTest-17.0.0 texts\n"
        f"    var t = List[String](capacity={len(break_texts)})\n",
    )
    for t in break_texts:
        lines.append(f"    t.append({t})\n")
    lines.append("    return t^\n")
    lines.append(
        "\n\ndef break_case_bounds_data() -> String:\n"
        "    # one line per case: <ncps> <b1> ... <bM> (boundary codepoint\n"
        "    # indices, including 0 and ncps)\n"
        '    return "' + "\\n".join(break_bounds) + '"\n',
    )
    return "".join(lines)


# ---------------------------------------------------------------------------
# Dump comparison mode


def check_dump(ref, dump_path):
    """Compare our classification with the Go change-point dump."""
    changes = []
    for raw in dump_path.read_text(encoding="utf-8").splitlines():
        if not raw:
            continue
        cp_s, dw, wc = raw.split("\t")
        changes.append((int(cp_s, 16), int(dw), int(wc)))
    # expand to full map
    go_dw = {}
    go_wc = {}
    prev_cp = None
    prev = (None, None)
    for cp, dw, wc in changes:
        if prev_cp is not None:
            for c in range(prev_cp, cp):
                go_dw[c], go_wc[c] = prev
        go_dw[cp], go_wc[cp] = dw, wc
        prev, prev_cp = (dw, wc), cp
    grapheme_width_of = {0: 0, 1: 1, 2: 2, 3: 1}
    diffs = []
    for cp in range(MAX_CP + 1):
        if 0xD800 <= cp <= 0xDFFF:
            continue  # surrogates: not valid UTF-8, excluded from the dump
        got_dw = go_dw.get(cp)
        got_wc = go_wc.get(cp)
        if got_dw is None or got_wc is None:
            continue
        # Effective grapheme-method width: ASCII is handled in code
        # (ascii_width), never via the table, so mirror that here.
        if cp < 0x80:
            mine_dw = 0 if cp <= 0x1F or cp == 0x7F else 1
        else:
            mine_dw = grapheme_width_of[ref.grapheme_cls.get(cp, 1)]
        mine_wc = ref.wc_class(cp)
        if mine_dw != got_dw or mine_wc != got_wc:
            diffs.append((cp, mine_dw, got_dw, mine_wc, got_wc))
    print(f"codepoints compared: {MAX_CP + 1 - 2048}")
    print(f"mismatches: {len(diffs)}")
    # coalesce into ranges for readability
    ranges = []
    for cp, mdw, gdw, mwc, gwc in diffs:
        if (
            ranges
            and ranges[-1][1] == cp - 1
            and (ranges[-1][2], ranges[-1][3], ranges[-1][4], ranges[-1][5])
            == (mdw, gdw, mwc, gwc)
        ):
            ranges[-1][1] = cp
        else:
            ranges.append([cp, cp, mdw, gdw, mwc, gwc])
    for lo, hi, mdw, gdw, mwc, gwc in ranges:
        span = f"U+{lo:04X}" if lo == hi else f"U+{lo:04X}..U+{hi:04X}"
        print(
            f"  {span}: grapheme mine={mdw} x/ansi={gdw} | wc mine={mwc} x/ansi={gwc}",
        )
    return len(diffs)


def main(argv) -> int:
    mode = argv[1] if len(argv) > 1 else "gen"
    if mode == "check-dump":
        ref = WidthRef()
        n = check_dump(ref, Path(argv[2]))
        return 0 if n == 0 else 2
    if mode != "gen":
        print(__doc__)
        return 1

    ref = WidthRef()
    ranges_grapheme = merge_ranges(ref.grapheme_cls)
    ranges_wc = merge_ranges(
        {cp: v for cp, v in ref.wc_cls.items() if cp >= 0x300},
    )
    ranges_mask = merge_ranges(ref.masks)

    tested, failures = validate_grapheme_break_test(ref)
    print(f"GraphemeBreakTest: {tested - failures}/{tested} lines match")
    if failures:
        return 2

    corpus_path = REPO / "testdata" / "golden" / "width" / "corpus.tsv"
    goldens_path = REPO / "testdata" / "golden" / "width" / "goldens.tsv"
    tested, failures = validate_corpus(ref, corpus_path, goldens_path)
    print(f"corpus reference check: {tested - failures}/{tested} entries match")
    if failures:
        return 2

    (REPO / "src" / "term" / "unicode_tables.mojo").write_text(
        gen_unicode_tables(ranges_grapheme, ranges_wc, ranges_mask),
        encoding="utf-8",
    )
    (REPO / "tests" / "w03_corpus_data.mojo").write_text(
        gen_corpus_data(corpus_path, goldens_path),
        encoding="utf-8",
    )
    print(
        f"emitted: src/term/unicode_tables.mojo "
        f"({len(ranges_grapheme)} grapheme + {len(ranges_wc)} wc "
        f"+ {len(ranges_mask)} mask ranges)",
    )
    print("emitted: tests/w03_corpus_data.mojo")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
