#!/usr/bin/env python3
"""Generate the W2.7 text test data for tui (task W2.7, spec 01 §4.15).

Source of truth: the lipgloss text goldens committed under
`tests/goldens/lipgloss/` (see tests/goldens/README.md; generated from the
pinned upstream Go libraries, decision D16). This script transcribes the
in-scope golden cases — every golden whose MANIFEST row pins one of
STY-175..STY-182 (`text/size.json`, `text/wrap.json`, the two raw
`text/wrap_*_open|styled.golden` files, `text/wrap_writer.json`,
`text/style_runes.json`, `text/style_ranges.json`) — into
`tests/w27_text_data.mojo`: one `SizeCase`/`WrapCase`/`RunesCase`/
`RangesCase` per JSON row (exact inputs, widths, breakpoints, indices and
expected bytes) and one `GoldenCase` per raw golden. The pre-styled wrap
inputs are transcribed byte for byte (they are `Style.Render` output of
the pinned styles); the style kinds for runes/ranges are carried as names
that `tests/test_w27_text.mojo` maps to `Style` constructions, mirroring
the upstream generator.

Regenerate in place (then reformat):
    python3 tools/style/gen_w27_text_data.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w27_text_data.mojo"

W27_IDS = ("STY-175", "STY-176", "STY-178", "STY-179", "STY-181", "STY-182")


def esc(data: bytes) -> str:
    """Escape raw golden bytes into a Mojo string literal body.

    ASCII escapes use Mojo escape sequences; UTF-8 payload bytes pass
    through unchanged (the emitted source is UTF-8, so multi-byte
    sequences must not be re-encoded).
    """
    out = bytearray()
    for byte in data:
        if byte == 0x5C:  # backslash
            out += b"\\\\"
        elif byte == 0x22:  # double quote
            out += b'\\"'
        elif byte == 0x1B:
            out += b"\\x1b"
        elif byte == 0x0A:
            out += b"\\n"
        elif byte == 0x0D:
            out += b"\\r"
        elif byte == 0x09:
            out += b"\\t"
        elif byte < 0x20 or byte == 0x7F:
            out += f"\\x{byte:02x}".encode()
        else:
            out.append(byte)
    return out.decode("utf-8")


def manifest_reqs(rel: str) -> str:
    """The MANIFEST.tsv requirement_ids for one golden file."""
    for row in (GOLDENS / "MANIFEST.tsv").read_text().splitlines()[1:]:
        cols = row.split("\t")
        if cols[0] == rel:
            return cols[1]
    raise SystemExit(f"{rel} is not in the MANIFEST")


def check_w27(rel: str) -> str:
    reqs = manifest_reqs(rel)
    pinned = reqs.split(",")
    if not any(i in pinned for i in W27_IDS):
        raise SystemExit(f"{rel} pins no W2.7 requirement (pinned: {reqs})")
    return reqs


# Descriptive tags for the size.json inputs (used by the STY-176 family).
SIZE_TAGS: dict[str, str] = {
    "": "empty",
    "a": "ascii",
    "hello": "ascii_word",
    "a\nbbb\ncc": "multiline",
    "\n": "one_blank",
    "\n\n": "two_blank",
    "a\n": "trailing_nl",
    "こんにちは": "wide_konnichiwa",
    "Nǐn hǎo": "wide_nin_hao",
    "你好世界": "wide_ni_hao_shi_jie",
    "e\u0301": "combining_e_acute",
    "a\u0300\u0301\u0302": "combining_multi",
    "👍": "emoji_thumbsup",
    "👍🏽": "emoji_skin_tone",
    "👩‍💻": "emoji_zwj_coder",
    "👨‍👩‍👧‍👦": "emoji_zwj_family",
    "🇯🇵": "flag_japan",
    "❤": "heart_text",
    "❤️": "heart_emoji",
    "☀️x": "sun_emoji_x",
    "\x1b[1mbold\x1b[m": "sgr_bold",
    "\x1b]8;;https://x\x07link\x1b]8;;\x07": "osc8_link",
    "\x1b[38;2;1;2;3m你\x1b[m": "sgr_truecolor_wide",
    "a\tb": "tab",
    "a\r\nb": "crlf",
    "a\rb": "cr",
    "​": "zero_width_space",
    "‍": "zero_width_joiner",
    "­": "soft_hyphen",
    "ｆｕｌｌ": "fullwidth",
    "한국어": "hangul",
    "ﾊﾝｶｸ": "halfwidth_kana",
    "Ω≈ç√": "greekish",
    "\u0101\u0308": "combining_macron",
    "ॐ": "devanagari",
    "நி": "tamil",
    "\x00": "nul",
    "\x07bell": "bell_prefix",
}

# Descriptive tags for the wrap.json inputs (used by the STY-178 family).
WRAP_TAGS: dict[str, str] = {
    "The quick brown fox jumps over the lazy dog": "fox",
    "supercalifragilisticexpialidocious": "super",
    "well-known hyphen-separated words": "hyphen",
    "こんにちは世界、元気ですか": "nihongo",
    "\U0001f469\u200d\U0001f4bb coder \U0001f468\u200d\U0001f469\u200d\U0001f467\u200d\U0001f466 family e\u0301e\u0301e\u0301": "emoji",
    "  leading and trailing spaces  ": "spaces",
    "line one\nline two is longer\n\nfour": "newlines",
    "tab\tseparated\twords": "tabs",
    "\x1b[38;2;255;0;0mred text that wraps across lines\x1b[m plain": "red",
    "\x1b[1;4mbold underline across many words\x1b[m tail": "boldul",
    "\x1b]8;;https://example.com\x07a long hyperlink label that wraps\x1b]8;;\x07": "link",
    "pre \x1b]8;id=7;https://example.com\x07\x1b[1mbold link text here\x1b[m\x1b]8;;\x07 post": "prelink",
    "\x1b[31mopen style never closed and wrapped": "open",
}


def fnum(x: float) -> str:
    """A Mojo Float64 literal for a JSON number."""
    return repr(float(x))


def size_cases() -> list[str]:
    lines: list[str] = []
    reqs = check_w27("text/size.json")
    data = json.loads((GOLDENS / "text/size.json").read_text())
    for case in data:
        inp = case["input"]
        if inp not in SIZE_TAGS:
            raise SystemExit(f"size.json input needs a tag: {inp!r}")
        name = f"size/{SIZE_TAGS[inp]}"
        lines.append("    cases.append(")
        lines.append(f'        SizeCase("{name}", "{reqs}",')
        lines.append(f'            "{esc(inp.encode())}",')
        lines.append(f'            {case["width"]}, {case["height"]},')
        lines.append("        )")
        lines.append("    )")
    return lines


def wrap_cases() -> list[str]:
    lines: list[str] = []
    reqs = check_w27("text/wrap.json")
    data = json.loads((GOLDENS / "text/wrap.json").read_text())
    for case in data:
        inp = case["input"]
        if inp not in WRAP_TAGS:
            raise SystemExit(f"wrap.json input needs a tag: {inp!r}")
        bp = "none" if case["breakpoints"] == "" else "dash"
        name = f"wrap/{WRAP_TAGS[inp]}/{case['width']}/{bp}"
        lines.append("    cases.append(")
        lines.append(f'        WrapCase("{name}", "{reqs}",')
        lines.append(f'            "{esc(inp.encode())}",')
        lines.append(f'            {case["width"]},')
        lines.append(f'            "{esc(case["breakpoints"].encode())}",')
        lines.append(f'            "{esc(case["output"].encode())}",')
        lines.append("        )")
        lines.append("    )")
    # The two raw wrap goldens (extra widths not in wrap.json).
    for rel, name in (
        ("text/wrap_hyperlink_styled.golden", "wrap/prelink_styled/8/none"),
        ("text/wrap_sgr_open.golden", "wrap/open_sgr/10/none"),
    ):
        reqs2 = check_w27(rel)
        inp = (
            "pre \x1b]8;id=7;https://example.com\x07\x1b[1mbold link text"
            " here\x1b[m\x1b]8;;\x07 post"
            if "hyperlink" in rel
            else "\x1b[31mopen style never closed and wrapped"
        )
        width = 8 if "hyperlink" in rel else 10
        lines.append("    cases.append(")
        lines.append(f'        WrapCase("{name}", "{reqs2}",')
        lines.append(f'            "{esc(inp.encode())}",')
        lines.append(f"            {width},")
        lines.append('            "",')
        lines.append(f'            "{esc((GOLDENS / rel).read_bytes())}",')
        lines.append("        )")
        lines.append("    )")
    return lines


def runes_cases() -> list[str]:
    lines: list[str] = []
    reqs = check_w27("text/style_runes.json")
    data = json.loads((GOLDENS / "text/style_runes.json").read_text())
    for i, case in enumerate(data):
        matched = "reverse"
        unmatched = "none"
        if i == len(data) - 1:
            matched = "bold"
            unmatched = "faint"
        idx = case["indices"] or []
        name = f"runes/{i}"
        lines.append("    cases.append(")
        lines.append(f'        RunesCase("{name}", "{reqs}",')
        lines.append(f'            "{esc(case["input"].encode())}",')
        lines.append(f"            {idx},")
        lines.append(f'            "{matched}", "{unmatched}",')
        lines.append(f'            "{esc(case["output"].encode())}",')
        lines.append("        )")
        lines.append("    )")
    return lines


def ranges_cases() -> list[str]:
    lines: list[str] = []
    reqs = check_w27("text/style_ranges.json")
    data = json.loads((GOLDENS / "text/style_ranges.json").read_text())
    for i, case in enumerate(data):
        rngs = case["ranges"] or []
        name = f"ranges/{i}"
        lines.append("    cases.append(")
        lines.append(f'        RangesCase("{name}", "{reqs}",')
        lines.append(f'            "{esc(case["input"].encode())}",')
        if rngs:
            lines.append(
                "            ["
                + ", ".join(str(r["start"]) for r in rngs)
                + "],",
            )
            lines.append(
                "            ["
                + ", ".join(str(r["end"]) for r in rngs)
                + "],",
            )
            lines.append(
                "            ["
                + ", ".join(f'"{r["style"]}"' for r in rngs)
                + "],",
            )
        else:
            lines.append("            [], [], [],")
        lines.append(f'            "{esc(case["output"].encode())}",')
        lines.append("        )")
        lines.append("    )")
    return lines


def golden_cases() -> list[str]:
    lines: list[str] = []
    rel = "text/wrap_writer.json"
    reqs = check_w27(rel)
    data = json.loads((GOLDENS / rel).read_text())
    lines.append("    cases.append(")
    lines.append(f'        GoldenCase("wrap_writer/golden", "{reqs}",')
    lines.append(f'            "{esc(data["output"].encode())}",')
    lines.append("        )")
    lines.append("    )")
    return lines


def emit(fn_name: str, struct: str, doc: str, body: list[str], out: list[str]):
    out.append("")
    out.append(f"def {fn_name}() raises -> List[{struct}]:")
    out.append(f'    """{doc}"""')
    out.append("    var cases = List[" + struct + "]()")
    out.extend(body)
    out.append("    return cases^")
    out.append("")


def main() -> None:
    out = [
        '"""W2.7 text golden data (generated — do not edit by hand).',
        "",
        "Task W2.7 (spec 01 §4.15, goldens tests/goldens/lipgloss).",
        "Generated by tools/style/gen_w27_text_data.py from the committed",
        "lipgloss text goldens: every golden whose MANIFEST row pins",
        "STY-175..STY-182 — text/size.json, text/wrap.json plus the two",
        "raw wrap goldens, text/wrap_writer.json, text/style_runes.json",
        "and text/style_ranges.json. The pre-styled wrap inputs are the",
        "Render bytes of the pinned styles, transcribed verbatim;",
        "runes/ranges styles are named kinds mapped to Style constructions",
        "in tests/test_w27_text.mojo.",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "@fieldwise_init",
        "struct SizeCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var input: String",
        "    var width: Int",
        "    var height: Int",
        "",
        "",
        "@fieldwise_init",
        "struct WrapCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var input: String",
        "    var wrap_width: Int",
        "    var breakpoints: String",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct RunesCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var input: String",
        "    var indices: List[Int]",
        "    var matched: String",
        "    var unmatched: String",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct GoldenCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct RangesCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var input: String",
        "    var starts: List[Int]",
        "    var ends: List[Int]",
        "    var styles: List[String]",
        "    var expected: String",
    ]
    emit(
        "size_cases",
        "SizeCase",
        "One case per text/size.json row (Width/Height/Size).",
        size_cases(),
        out,
    )
    emit(
        "wrap_cases",
        "WrapCase",
        "One case per text/wrap.json row plus the two raw wrap goldens.",
        wrap_cases(),
        out,
    )
    emit(
        "runes_cases",
        "RunesCase",
        "One case per text/style_runes.json row.",
        runes_cases(),
        out,
    )
    emit(
        "ranges_cases",
        "RangesCase",
        "One case per text/style_ranges.json row.",
        ranges_cases(),
        out,
    )
    emit(
        "text_goldens",
        "GoldenCase",
        "One case per remaining raw golden (wrap writer output).",
        golden_cases(),
        out,
    )
    OUT.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
