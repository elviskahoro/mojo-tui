"""GENERATED FILE - do not edit by hand.

Progress goldens (tests/goldens/bubbles/help, bubbles@1deada9, D16).
Regenerate with `python3 -I tools/bubbles/gen_help_data.py`."""

from std.collections import List


def help_goldens() -> List[String]:
    var o = List[String]()
    o.append("empty_full")
    o.append("")
    o.append("empty_short")
    o.append("")
    o.append("full_default")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m        "
        " \x1b[38;2;60;60;60m    \x1b[m\x1b[38;2;98;98;98m/\x1b[m  "
        " \x1b[38;2;74;74;74mfilter\x1b[m      \x1b[38;2;60;60;60m   "
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m \x1b[38;2;74;74;74mquit\x1b[m     "
        " \n\x1b[38;2;98;98;98m↓/j\x1b[m    \x1b[38;2;74;74;74mdown\x1b[m          "
        " \x1b[38;2;98;98;98mesc\x1b[m \x1b[38;2;74;74;74mclear filter\x1b[m   "
        " \x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mclose"
        " help\x1b[m\n\x1b[38;2;98;98;98mg/home\x1b[m \x1b[38;2;74;74;74mgo to"
        " start\x1b[m                                   "
        " \n\x1b[38;2;98;98;98mG/end\x1b[m  \x1b[38;2;74;74;74mgo to end\x1b[m         "
        "                             "
    )
    o.append("full_default.plain")
    o.append(
        "↑/k    up             /   filter          q quit      \n↓/j    down          "
        " esc clear filter    ? close help\ng/home go to start                         "
        "           \nG/end  go to end                                      "
    )
    o.append("full_explicit_styles")
    o.append(
        "\x1b[1;38;2;90;212;230m↑/k\x1b[m    \x1b[38;2;139;136;143mup\x1b[m        "
        " \x1b[38;2;105;103;108m | \x1b[m\x1b[1;38;2;90;212;230m/\x1b[m  "
        " \x1b[38;2;139;136;143mfilter\x1b[m      \x1b[38;2;105;103;108m |"
        " \x1b[m\x1b[1;38;2;90;212;230mq\x1b[m \x1b[38;2;139;136;143mquit\x1b[m     "
        " \n\x1b[1;38;2;90;212;230m↓/j\x1b[m    \x1b[38;2;139;136;143mdown\x1b[m       "
        "   \x1b[1;38;2;90;212;230mesc\x1b[m \x1b[38;2;139;136;143mclear filter\x1b[m  "
        " \x1b[1;38;2;90;212;230m?\x1b[m \x1b[38;2;139;136;143mclose"
        " help\x1b[m\n\x1b[1;38;2;90;212;230mg/home\x1b[m \x1b[38;2;139;136;143mgo to"
        " start\x1b[m                                 "
        " \n\x1b[1;38;2;90;212;230mG/end\x1b[m  \x1b[38;2;139;136;143mgo to end\x1b[m  "
        "                                  "
    )
    o.append("full_width_01")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m        "
        " \x1b[38;2;60;60;60m    \x1b[m\x1b[38;2;98;98;98m/\x1b[m  "
        " \x1b[38;2;74;74;74mfilter\x1b[m      \x1b[38;2;60;60;60m   "
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m \x1b[38;2;74;74;74mquit\x1b[m     "
        " \n\x1b[38;2;98;98;98m↓/j\x1b[m    \x1b[38;2;74;74;74mdown\x1b[m          "
        " \x1b[38;2;98;98;98mesc\x1b[m \x1b[38;2;74;74;74mclear filter\x1b[m   "
        " \x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mclose"
        " help\x1b[m\n\x1b[38;2;98;98;98mg/home\x1b[m \x1b[38;2;74;74;74mgo to"
        " start\x1b[m                                   "
        " \n\x1b[38;2;98;98;98mG/end\x1b[m  \x1b[38;2;74;74;74mgo to end\x1b[m         "
        "                             "
    )
    o.append("full_width_01.plain")
    o.append(
        "↑/k    up             /   filter          q quit      \n↓/j    down          "
        " esc clear filter    ? close help\ng/home go to start                         "
        "           \nG/end  go to end                                      "
    )
    o.append("full_width_10")
    o.append(" \x1b[38;2;60;60;60m…\x1b[m")
    o.append("full_width_10.plain")
    o.append(" …")
    o.append("full_width_20")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m        "
        " \x1b[38;2;60;60;60m    \x1b[m\x1b[38;2;98;98;98m/\x1b[m  "
        " \x1b[38;2;74;74;74mfilter\x1b[m      \x1b[38;2;60;60;60m   "
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m \x1b[38;2;74;74;74mquit\x1b[m     "
        " \n\x1b[38;2;98;98;98m↓/j\x1b[m    \x1b[38;2;74;74;74mdown\x1b[m          "
        " \x1b[38;2;98;98;98mesc\x1b[m \x1b[38;2;74;74;74mclear filter\x1b[m   "
        " \x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mclose"
        " help\x1b[m\n\x1b[38;2;98;98;98mg/home\x1b[m \x1b[38;2;74;74;74mgo to"
        " start\x1b[m                                   "
        " \n\x1b[38;2;98;98;98mG/end\x1b[m  \x1b[38;2;74;74;74mgo to end\x1b[m         "
        "                             "
    )
    o.append("full_width_20.plain")
    o.append(
        "↑/k    up             /   filter          q quit      \n↓/j    down          "
        " esc clear filter    ? close help\ng/home go to start                         "
        "           \nG/end  go to end                                      "
    )
    o.append("full_width_25")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m         "
        " \x1b[38;2;60;60;60m…\x1b[m\n\x1b[38;2;98;98;98m↓/j\x1b[m   "
        " \x1b[38;2;74;74;74mdown\x1b[m         \n\x1b[38;2;98;98;98mg/home\x1b[m"
        " \x1b[38;2;74;74;74mgo to start\x1b[m  \n\x1b[38;2;98;98;98mG/end\x1b[m "
        " \x1b[38;2;74;74;74mgo to end\x1b[m    "
    )
    o.append("full_width_25.plain")
    o.append(
        "↑/k    up          …\n↓/j    down         \ng/home go to start  \nG/end  go to"
        " end    "
    )
    o.append("full_width_30")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m         "
        " \x1b[38;2;60;60;60m…\x1b[m\n\x1b[38;2;98;98;98m↓/j\x1b[m   "
        " \x1b[38;2;74;74;74mdown\x1b[m         \n\x1b[38;2;98;98;98mg/home\x1b[m"
        " \x1b[38;2;74;74;74mgo to start\x1b[m  \n\x1b[38;2;98;98;98mG/end\x1b[m "
        " \x1b[38;2;74;74;74mgo to end\x1b[m    "
    )
    o.append("full_width_30.plain")
    o.append(
        "↑/k    up          …\n↓/j    down         \ng/home go to start  \nG/end  go to"
        " end    "
    )
    o.append("full_width_40")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m        "
        " \x1b[38;2;60;60;60m    \x1b[m\x1b[38;2;98;98;98m/\x1b[m  "
        " \x1b[38;2;74;74;74mfilter\x1b[m      \x1b[38;2;60;60;60m   "
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m \x1b[38;2;74;74;74mquit\x1b[m     "
        " \n\x1b[38;2;98;98;98m↓/j\x1b[m    \x1b[38;2;74;74;74mdown\x1b[m          "
        " \x1b[38;2;98;98;98mesc\x1b[m \x1b[38;2;74;74;74mclear filter\x1b[m   "
        " \x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mclose"
        " help\x1b[m\n\x1b[38;2;98;98;98mg/home\x1b[m \x1b[38;2;74;74;74mgo to"
        " start\x1b[m                                   "
        " \n\x1b[38;2;98;98;98mG/end\x1b[m  \x1b[38;2;74;74;74mgo to end\x1b[m         "
        "                             "
    )
    o.append("full_width_40.plain")
    o.append(
        "↑/k    up             /   filter          q quit      \n↓/j    down          "
        " esc clear filter    ? close help\ng/home go to start                         "
        "           \nG/end  go to end                                      "
    )
    o.append("full_width_60")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m    \x1b[38;2;74;74;74mup\x1b[m        "
        " \x1b[38;2;60;60;60m    \x1b[m\x1b[38;2;98;98;98m/\x1b[m  "
        " \x1b[38;2;74;74;74mfilter\x1b[m      \x1b[38;2;60;60;60m   "
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m \x1b[38;2;74;74;74mquit\x1b[m     "
        " \n\x1b[38;2;98;98;98m↓/j\x1b[m    \x1b[38;2;74;74;74mdown\x1b[m          "
        " \x1b[38;2;98;98;98mesc\x1b[m \x1b[38;2;74;74;74mclear filter\x1b[m   "
        " \x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mclose"
        " help\x1b[m\n\x1b[38;2;98;98;98mg/home\x1b[m \x1b[38;2;74;74;74mgo to"
        " start\x1b[m                                   "
        " \n\x1b[38;2;98;98;98mG/end\x1b[m  \x1b[38;2;74;74;74mgo to end\x1b[m         "
        "                             "
    )
    o.append("full_width_60.plain")
    o.append(
        "↑/k    up             /   filter          q quit      \n↓/j    down          "
        " esc clear filter    ? close help\ng/home go to start                         "
        "           \nG/end  go to end                                      "
    )
    o.append("short_default")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m"
        " \x1b[38;2;74;74;74mdown\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m/\x1b[m"
        " \x1b[38;2;74;74;74mfilter\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m"
        " \x1b[38;2;74;74;74mquit\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mmore\x1b[m"
    )
    o.append("short_default.plain")
    o.append("↑/k up • ↓/j down • / filter • q quit • ? more")
    o.append("short_explicit_styles")
    o.append(
        "\x1b[38;2;90;212;230m↑/k\x1b[m"
        " \x1b[38;2;139;136;143mup\x1b[m\x1b[38;2;105;103;108m |"
        " \x1b[m\x1b[38;2;90;212;230m↓/j\x1b[m"
        " \x1b[38;2;139;136;143mdown\x1b[m\x1b[38;2;105;103;108m |"
        " \x1b[m\x1b[38;2;90;212;230m/\x1b[m"
        " \x1b[38;2;139;136;143mfilter\x1b[m\x1b[38;2;105;103;108m |"
        " \x1b[m\x1b[38;2;90;212;230mq\x1b[m"
        " \x1b[38;2;139;136;143mquit\x1b[m\x1b[38;2;105;103;108m |"
        " \x1b[m\x1b[38;2;90;212;230m?\x1b[m \x1b[38;2;139;136;143mmore\x1b[m"
    )
    o.append("short_explicit_styles_width_24")
    o.append(
        "\x1b[38;2;90;212;230m↑/k\x1b[m"
        " \x1b[38;2;139;136;143mup\x1b[m\x1b[38;2;105;103;108m |"
        " \x1b[m\x1b[38;2;90;212;230m↓/j\x1b[m \x1b[38;2;139;136;143mdown\x1b[m"
        " \x1b[38;2;105;103;108m...\x1b[m"
    )
    o.append("short_width_01")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m"
        " \x1b[38;2;74;74;74mdown\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m/\x1b[m"
        " \x1b[38;2;74;74;74mfilter\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m"
        " \x1b[38;2;74;74;74mquit\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mmore\x1b[m"
    )
    o.append("short_width_01.plain")
    o.append("↑/k up • ↓/j down • / filter • q quit • ? more")
    o.append("short_width_10")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m"
        " \x1b[38;2;60;60;60m…\x1b[m"
    )
    o.append("short_width_10.plain")
    o.append("↑/k up …")
    o.append("short_width_20")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m \x1b[38;2;74;74;74mdown\x1b[m"
        " \x1b[38;2;60;60;60m…\x1b[m"
    )
    o.append("short_width_20.plain")
    o.append("↑/k up • ↓/j down …")
    o.append("short_width_25")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m \x1b[38;2;74;74;74mdown\x1b[m"
        " \x1b[38;2;60;60;60m…\x1b[m"
    )
    o.append("short_width_25.plain")
    o.append("↑/k up • ↓/j down …")
    o.append("short_width_30")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m"
        " \x1b[38;2;74;74;74mdown\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m/\x1b[m"
        " \x1b[38;2;74;74;74mfilter\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m"
        " \x1b[38;2;74;74;74mquit\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mmore\x1b[m"
    )
    o.append("short_width_30.plain")
    o.append("↑/k up • ↓/j down • / filter • q quit • ? more")
    o.append("short_width_40")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m"
        " \x1b[38;2;74;74;74mdown\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m/\x1b[m"
        " \x1b[38;2;74;74;74mfilter\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m \x1b[38;2;74;74;74mquit\x1b[m"
        " \x1b[38;2;60;60;60m…\x1b[m"
    )
    o.append("short_width_40.plain")
    o.append("↑/k up • ↓/j down • / filter • q quit …")
    o.append("short_width_60")
    o.append(
        "\x1b[38;2;98;98;98m↑/k\x1b[m \x1b[38;2;74;74;74mup\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m↓/j\x1b[m"
        " \x1b[38;2;74;74;74mdown\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m/\x1b[m"
        " \x1b[38;2;74;74;74mfilter\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98mq\x1b[m"
        " \x1b[38;2;74;74;74mquit\x1b[m\x1b[38;2;60;60;60m •"
        " \x1b[m\x1b[38;2;98;98;98m?\x1b[m \x1b[38;2;74;74;74mmore\x1b[m"
    )
    o.append("short_width_60.plain")
    o.append("↑/k up • ↓/j down • / filter • q quit • ? more")
    return o^
