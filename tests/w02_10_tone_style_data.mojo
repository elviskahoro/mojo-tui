"""GENERATED FILE — do not edit by hand.

Golden expectations for tests/test_w02_10_tone_style.mojo (task W2.10,
spec 07-tone.md), embedded as Mojo source because the Mojo test runner
has no golden-file reader (precedent: tests/tone_golden_data.mojo and
tests/w03_corpus_data.mojo).

Regenerate with `python3 tools/tone/gen_w210_data.py gen` (the generator
self-validates every source row before emitting). Sources:

- tests/goldens/tone/blend/blend1d.json (TONE-053), generated from the
  pinned upstream lipgloss by tests/goldens/gen; stop names resolved to
  Key numeric values via tests/goldens/tone/palette.tsv.
- README decision D8 (TONE-063): the monokai_spectrum roles and hexes,
  pinned in the generator (owner decision 2026-11-18, not upstream).
"""

from std.collections import List


@fieldwise_init
struct GoldenBlend1D(Copyable, Movable):
    """One blend1d.json case (TONE-053): stops as Key values, expected
    #RRGGBB per step."""

    var steps: Int
    var stops: List[Int]
    var hex: List[String]


@fieldwise_init
struct GoldenMonokaiRole(Copyable, Movable):
    """One README D8 row (TONE-063): role name and #rrggbb hex."""

    var role: String
    var hex: String


def golden_blend1d() -> List[GoldenBlend1D]:
    var out = List[GoldenBlend1D]()
    var stops_0 = List[Int](capacity=2)
    stops_0.append(29)
    stops_0.append(17)
    var hex_0 = List[String](capacity=4)
    hex_0.append("#8B75FF")
    hex_0.append("#B67AFF")
    hex_0.append("#DC7FFF")
    hex_0.append("#FF84FF")
    out.append(GoldenBlend1D(4, stops_0^, hex_0^))
    var stops_1 = List[Int](capacity=2)
    stops_1.append(29)
    stops_1.append(17)
    var hex_1 = List[String](capacity=1)
    hex_1.append("#8B75FF")
    out.append(GoldenBlend1D(1, stops_1^, hex_1^))
    var stops_2 = List[Int](capacity=2)
    stops_2.append(29)
    stops_2.append(17)
    var hex_2 = List[String](capacity=2)
    hex_2.append("#8B75FF")
    hex_2.append("#FF84FF")
    out.append(GoldenBlend1D(2, stops_2^, hex_2^))
    var stops_3 = List[Int](capacity=2)
    stops_3.append(29)
    stops_3.append(17)
    var hex_3 = List[String](capacity=10)
    hex_3.append("#8B75FF")
    hex_3.append("#9A77FF")
    hex_3.append("#A978FF")
    hex_3.append("#B67AFF")
    hex_3.append("#C37CFF")
    hex_3.append("#D07EFF")
    hex_3.append("#DC7FFF")
    hex_3.append("#E881FF")
    hex_3.append("#F482FF")
    hex_3.append("#FF84FF")
    out.append(GoldenBlend1D(10, stops_3^, hex_3^))
    var stops_4 = List[Int](capacity=2)
    stops_4.append(44)
    stops_4.append(47)
    var hex_4 = List[String](capacity=10)
    hex_4.append("#68FFD6")
    hex_4.append("#7EFFCF")
    hex_4.append("#91FFC8")
    hex_4.append("#A1FFC1")
    hex_4.append("#AFFFBA")
    hex_4.append("#BCFFB3")
    hex_4.append("#C8FFAC")
    hex_4.append("#D3FFA5")
    hex_4.append("#DEFF9E")
    hex_4.append("#E8FE96")
    out.append(GoldenBlend1D(10, stops_4^, hex_4^))
    var stops_5 = List[Int](capacity=6)
    stops_5.append(5)
    stops_5.append(7)
    stops_5.append(11)
    stops_5.append(22)
    stops_5.append(37)
    stops_5.append(40)
    var hex_5 = List[String](capacity=20)
    hex_5.append("#FF937D")
    hex_5.append("#FF817D")
    hex_5.append("#FF6D7D")
    hex_5.append("#FF577D")
    hex_5.append("#FF577D")
    hex_5.append("#FF5E8C")
    hex_5.append("#FF669B")
    hex_5.append("#FF6DAA")
    hex_5.append("#FF6DAA")
    hex_5.append("#EF65C7")
    hex_5.append("#DB5FE3")
    hex_5.append("#C259FF")
    hex_5.append("#C259FF")
    hex_5.append("#A079FF")
    hex_5.append("#7391FF")
    hex_5.append("#00A4FF")
    hex_5.append("#00A4FF")
    hex_5.append("#1EB7F3")
    hex_5.append("#20CAE6")
    hex_5.append("#0ADCD9")
    out.append(GoldenBlend1D(20, stops_5^, hex_5^))
    var stops_6 = List[Int](capacity=1)
    stops_6.append(28)
    var hex_6 = List[String](capacity=7)
    hex_6.append("#6B50FF")
    hex_6.append("#6B50FF")
    hex_6.append("#6B50FF")
    hex_6.append("#6B50FF")
    hex_6.append("#6B50FF")
    hex_6.append("#6B50FF")
    hex_6.append("#6B50FF")
    out.append(GoldenBlend1D(7, stops_6^, hex_6^))
    return out^


def golden_monokai_roles() -> List[GoldenMonokaiRole]:
    var out = List[GoldenMonokaiRole]()
    out.append(GoldenMonokaiRole("background", "#222222"))
    out.append(GoldenMonokaiRole("foreground", "#f7f1ff"))
    out.append(GoldenMonokaiRole("red", "#fc618d"))
    out.append(GoldenMonokaiRole("orange", "#fd9353"))
    out.append(GoldenMonokaiRole("yellow", "#fce566"))
    out.append(GoldenMonokaiRole("green", "#7bd88f"))
    out.append(GoldenMonokaiRole("blue", "#5ad4e6"))
    out.append(GoldenMonokaiRole("purple", "#948ae3"))
    out.append(GoldenMonokaiRole("dimmed", "#8b888f"))
    out.append(GoldenMonokaiRole("gray", "#69676c"))
    return out^
