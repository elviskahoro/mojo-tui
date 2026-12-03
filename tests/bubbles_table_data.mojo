"""GENERATED FILE - do not edit by hand.

Progress goldens (tests/goldens/bubbles/table, bubbles@1deada9, D16).
Regenerate with `python3 -I tools/bubbles/gen_table_data.py`."""

from std.collections import List


def table_goldens() -> List[String]:
    var o = List[String]()
    o.append("default_styles_focused")
    o.append(
        " \x1b[1m#  \x1b[m  \x1b[1mName            \x1b[m  \x1b[1mStars \x1b[m"
        " \n\x1b[1;38;5;212m 1    Item number 1     *      \x1b[m\n 2    Item number 2 "
        "    **     \n 3    Item number 3     ***    \n 4    Item number 4     ****  "
        " \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("default_styles_focused.plain")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("explicit_styles")
    o.append(
        " \x1b[1;38;2;90;212;230m#  \x1b[m  \x1b[1;38;2;90;212;230mName           "
        " \x1b[m  \x1b[1;38;2;90;212;230mStars \x1b[m \n 1    Item number 1     *     "
        " \n 2    Item number 2     **     \n\x1b[1;38;2;252;229;102m 3    Item number"
        " 3     ***    \x1b[m\n 4    Item number 4     ****   "
    )
    o.append("from_values")
    o.append(
        " \x1b[1mA   \x1b[m  \x1b[1mB   \x1b[m \n\x1b[1;38;5;212m a1    b1   \x1b[m\n"
        " a2    b2   \n a3    b3   \n            "
    )
    o.append("from_values.plain")
    o.append(" A     B    \n a1    b1   \n a2    b2   \n a3    b3   \n            ")
    o.append("help_full")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m        "
        " \x1b[38;2;60;60;60m    \x1b[m\x1b[38;2;98;98;98mb/pgup\x1b[m"
        " \x1b[38;2;74;74;74mpage up\x1b[m    \n\x1b[38;2;98;98;98m↓/j\x1b[m   "
        " \x1b[38;2;74;74;74mdown\x1b[m           \x1b[38;2;98;98;98mf/pgdn\x1b[m"
        " \x1b[38;2;74;74;74mpage down\x1b[m  \n\x1b[38;2;98;98;98mg/home\x1b[m"
        " \x1b[38;2;74;74;74mgo to start\x1b[m    \x1b[38;2;98;98;98mu\x1b[m     "
        " \x1b[38;2;74;74;74m½ page up\x1b[m  \n\x1b[38;2;98;98;98mG/end\x1b[m "
        " \x1b[38;2;74;74;74mgo to end\x1b[m      \x1b[38;2;98;98;98md\x1b[m     "
        " \x1b[38;2;74;74;74m½ page down\x1b[m"
    )
    o.append("help_full.plain")
    o.append(
        "↑/k    up             b/pgup page up    \n↓/j    down           f/pgdn page"
        " down  \ng/home go to start    u      ½ page up  \nG/end  go to end      d    "
        "  ½ page down"
    )
    o.append("help_short")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m \x1b[38;2;74;74;74mdown\x1b[m"
    )
    o.append("help_short.plain")
    o.append("↑/k up • ↓/j down")
    o.append("truncation_wide_ansi")
    o.append(
        " \x1b[1mWide ti…\x1b[m  \x1b[1mEmoji\x1b[m \n\x1b[1;38;5;212m 日本語…   😀😀…"
        " \x1b[m   \n \x1b[38;2;252;97;141mstyled …\x1b[m  ok       \n               "
        "     "
    )
    o.append("truncation_wide_ansi.plain")
    o.append(
        " Wide ti…  Emoji \n 日本語…   😀😀…    \n styled …  ok       \n                    "
    )
    o.append("upstream_skipped_centered_in_a_box")
    o.append(
        "┌────────────────────────────────────────────────────────────────────────────────┐\n│"
        "           Name                       Country of Orig…  Dunk-able             "
        "  │\n│ Chocolate Digestives       UK                Yes                       "
        "        │\n│ Tim Tams                   Australia         No                  "
        "              │\n│ Hobnobs                    UK                Yes           "
        "                    │\n│                                                      "
        "                          │\n│                                                "
        "                               "
        " │\n└────────────────────────────────────────────────────────────────────────────────┘"
    )
    o.append("upstream_skipped_width_less_than_columns")
    o.append(
        " Name                       Country of Orig…  Dunk-able    \n Chocolate"
        " Digestives       UK\n Tim Tams                   Au\n Hobnobs                "
        "    UK\n                              \n                              \n      "
        "                        \n                              \n                    "
        "          \n                              \n                              \n  "
        "                            \n                              \n                "
        "              \n                              "
    )
    return o^


def navigation_rows() -> List[String]:
    var o = List[String]()
    o.append("(initial)")
    o.append("0")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("down")
    o.append("1")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("j")
    o.append("2")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("j")
    o.append("3")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("j")
    o.append("4")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("j")
    o.append("5")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("j")
    o.append("6")
    o.append(
        " #    Name              Stars  \n 2    Item number 2     **     \n 3    Item"
        " number 3     ***    \n 4    Item number 4     ****   \n 5    Item number 5   "
        "  *****  \n 6    Item number 6     ****** \n 7    Item number 7            "
    )
    o.append("j")
    o.append("7")
    o.append(
        " #    Name              Stars  \n 3    Item number 3     ***    \n 4    Item"
        " number 4     ****   \n 5    Item number 5     *****  \n 6    Item number 6   "
        "  ****** \n 7    Item number 7            \n 8    Item number 8     *      "
    )
    o.append("pgdown")
    o.append("13")
    o.append(
        " #    Name              Stars  \n 9    Item number 9     **     \n 10   Item"
        " number 10    ***    \n 11   Item number 11    ****   \n 12   Item number 12  "
        "  *****  \n 13   Item number 13    ****** \n 14   Item number 14           "
    )
    o.append("f")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 15   Item number 15    *      \n 16   Item"
        " number 16    **     \n 17   Item number 17    ***    \n 18   Item number 18  "
        "  ****   \n 19   Item number 19    *****  \n 20   Item number 20    ****** "
    )
    o.append("space")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 15   Item number 15    *      \n 16   Item"
        " number 16    **     \n 17   Item number 17    ***    \n 18   Item number 18  "
        "  ****   \n 19   Item number 19    *****  \n 20   Item number 20    ****** "
    )
    o.append("d")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 15   Item number 15    *      \n 16   Item"
        " number 16    **     \n 17   Item number 17    ***    \n 18   Item number 18  "
        "  ****   \n 19   Item number 19    *****  \n 20   Item number 20    ****** "
    )
    o.append("ctrl+d")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 15   Item number 15    *      \n 16   Item"
        " number 16    **     \n 17   Item number 17    ***    \n 18   Item number 18  "
        "  ****   \n 19   Item number 19    *****  \n 20   Item number 20    ****** "
    )
    o.append("up")
    o.append("18")
    o.append(
        " #    Name              Stars  \n 14   Item number 14           \n 15   Item"
        " number 15    *      \n 16   Item number 16    **     \n 17   Item number 17  "
        "  ***    \n 18   Item number 18    ****   \n 19   Item number 19    *****  "
    )
    o.append("k")
    o.append("17")
    o.append(
        " #    Name              Stars  \n 14   Item number 14           \n 15   Item"
        " number 15    *      \n 16   Item number 16    **     \n 17   Item number 17  "
        "  ***    \n 18   Item number 18    ****   \n 19   Item number 19    *****  "
    )
    o.append("b")
    o.append("11")
    o.append(
        " #    Name              Stars  \n 9    Item number 9     **     \n 10   Item"
        " number 10    ***    \n 11   Item number 11    ****   \n 12   Item number 12  "
        "  *****  \n 13   Item number 13    ****** \n 14   Item number 14           "
    )
    o.append("pgup")
    o.append("5")
    o.append(
        " #    Name              Stars  \n 6    Item number 6     ****** \n 7    Item"
        " number 7            \n 8    Item number 8     *      \n 9    Item number 9   "
        "  **     \n 10   Item number 10    ***    \n 11   Item number 11    ****   "
    )
    o.append("u")
    o.append("2")
    o.append(
        " #    Name              Stars  \n 3    Item number 3     ***    \n 4    Item"
        " number 4     ****   \n 5    Item number 5     *****  \n 6    Item number 6   "
        "  ****** \n 7    Item number 7            \n 8    Item number 8     *      "
    )
    o.append("ctrl+u")
    o.append("0")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("G")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 15   Item number 15    *      \n 16   Item"
        " number 16    **     \n 17   Item number 17    ***    \n 18   Item number 18  "
        "  ****   \n 19   Item number 19    *****  \n 20   Item number 20    ****** "
    )
    o.append("end")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 15   Item number 15    *      \n 16   Item"
        " number 16    **     \n 17   Item number 17    ***    \n 18   Item number 18  "
        "  ****   \n 19   Item number 19    *****  \n 20   Item number 20    ****** "
    )
    o.append("g")
    o.append("0")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("home")
    o.append("0")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("down while blurred (ignored)")
    o.append("0")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("MoveDown(3) while blurred")
    o.append("3")
    o.append(
        " #    Name              Stars  \n 1    Item number 1     *      \n 2    Item"
        " number 2     **     \n 3    Item number 3     ***    \n 4    Item number 4   "
        "  ****   \n 5    Item number 5     *****  \n 6    Item number 6     ****** "
    )
    o.append("SetCursor(50) clamps")
    o.append("19")
    o.append(
        " #    Name              Stars  \n 14   Item number 14           \n 15   Item"
        " number 15    *      \n 16   Item number 16    **     \n 17   Item number 17  "
        "  ***    \n 18   Item number 18    ****   \n 19   Item number 19    *****  "
    )
    return o^


def simple_rows() -> List[String]:
    var o = List[String]()
    o.append("-1")
    o.append(" A     B    \n            \n            \n            \n            ")
    o.append(" \x1b[1m#  \x1b[m  \x1b[1mName            \x1b[m  \x1b[1mStars \x1b[m \n")
    o.append("3")
    return o^
