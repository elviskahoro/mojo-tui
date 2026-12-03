"""GENERATED FILE - do not edit by hand.

Textinput goldens (tests/goldens/bubbles/list, bubbles@1deada9, D16).
Regenerate with `python3 -I tools/bubbles/gen_list_data.py`."""

from std.collections import List


def plain_views() -> List[String]:
    var o = List[String]()
    o.append("additional_help_no_quit")
    o.append(
        "   Fruits                                      \n                             "
        "                  \n  3 items                                      \n         "
        "                                      \n│ Apple                               "
        "         \n│ Fruit number 1, a apple                      \n                  "
        "                             \n                                              "
        " \n                                               \n  •••                     "
        "                     \n                                               \n  ↑/k"
        " up • ↓/j down • / filter • a add • ? more"
    )
    o.append("all_chrome_hidden")
    o.append(
        "                           \n│ Apple                    \n│ Fruit number 1, a"
        " apple  \n                           \n  Apricot                  \n  Fruit"
        " number 2, a apricot\n                           \n  Avocado                 "
        " \n  Fruit number 3, a avocado\n                           \n                 "
        "          \n                           "
    )
    o.append("all_chrome_hidden_no_filtering")
    o.append(
        "│ Apple                    \n│ Fruit number 1, a apple  \n                    "
        "       \n  Apricot                  \n  Fruit number 2, a apricot\n           "
        "                \n  Avocado                  \n  Fruit number 3, a avocado\n  "
        "                         \n                           \n                      "
        "     \n                           "
    )
    o.append("compact_no_description")
    o.append(
        "   Compact                                        \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n  Apricot                                         \n"
        "  Avocado                                         \n  Banana                  "
        "                        \n  Blackberry                                      \n"
        "  Blueberry                                       \n  Cherry                  "
        "                        \n                                                  \n"
        "  ••••                                            \n                          "
        "                        \n  ↑/k up • ↓/j down • / filter • v select • ? more"
    )
    o.append("default_00_items_40x20")
    o.append(
        "   Fruits          \n                   \n  No items         \n               "
        "    \nNo items.          \n                   \n                   \n         "
        "          \n                   \n                   \n                   \n   "
        "                \n                   \n                   \n                  "
        " \n                   \n                   \n                   \n            "
        "       \n  v select • ? more"
    )
    o.append("default_01_items_40x20")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  1 item                                          \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("default_25_items_40x20")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("default_25_items_selected_7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n  Blackberry              "
        "                        \n  Fruit number 5, a blackberry                    \n"
        "                                                  \n  Blueberry               "
        "                        \n  Fruit number 6, a blueberry                     \n"
        "                                                  \n  Cherry                  "
        "                        \n  Fruit number 7, a cherry                        \n"
        "                                                  \n│ Clementine              "
        "                        \n│ Fruit number 8, a clementine                    \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("filter_applied")
    o.append(
        "   Fruits                       \n                                \n  “ap” 5"
        " items • 20 filtered    \n                                \n│ Apple           "
        "              \n│ Fruit number 1, a apple       \n                            "
        "    \n  Apricot                       \n  Fruit number 2, a apricot     \n    "
        "                            \n  Papaya                        \n  Fruit number"
        " 25, a papaya     \n                                \n  Grape                 "
        "        \n  Fruit number 15, a grape      \n                                \n"
        "                                \n  ••                            \n          "
        "                      \n  ↑/k up • ↓/j down • / filter …"
    )
    o.append("filtering_empty")
    o.append(
        "  Filter:                               \n                                    "
        "    \n  25 items                              \n                              "
        "          \n  Apple                                 \n  Fruit number 1, a"
        " apple               \n                                        \n  Apricot    "
        "                           \n  Fruit number 2, a apricot             \n       "
        "                                 \n  Avocado                               \n "
        " Fruit number 3, a avocado             \n                                     "
        "   \n  Banana                                \n  Fruit number 4, a banana     "
        "         \n                                        \n                         "
        "               \n  •••••••                               \n                   "
        "                     \n  esc cancel                            "
    )
    o.append("filtering_matches")
    o.append(
        "  Filter: ap                            \n                                    "
        "    \n  5 items • 20 filtered                 \n                              "
        "          \n  Apple                                 \n  Fruit number 1, a"
        " apple               \n                                        \n  Apricot    "
        "                           \n  Fruit number 2, a apricot             \n       "
        "                                 \n  Papaya                                \n "
        " Fruit number 25, a papaya             \n                                     "
        "   \n  Grape                                 \n  Fruit number 15, a grape     "
        "         \n                                        \n                         "
        "               \n  ••••                                  \n                   "
        "                     \n  enter apply filter • esc cancel       "
    )
    o.append("filtering_nothing_matched")
    o.append(
        "  Filter: zzq                           \n                                    "
        "    \n  Nothing matched • 25 filtered         \n                              "
        "          \n                                        \n                        "
        "                \n                                        \n                  "
        "                      \n                                        \n            "
        "                            \n                                        \n      "
        "                                  \n                                        \n"
        "                                        \n                                    "
        "    \n                                        \n                              "
        "          \n                                        \n                        "
        "                \n  enter apply filter • esc cancel       "
    )
    o.append("help_full")
    o.append(
        "   Fruits                           \n                                    \n "
        " 25 items                          \n                                    \n "
        " Blackberry                        \n  Fruit number 5, a blackberry      \n   "
        "                                 \n  Blueberry                         \n "
        " Fruit number 6, a blueberry       \n                                    \n "
        " Cherry                            \n  Fruit number 7, a cherry          \n   "
        "                                 \n│ Clementine                        \n│"
        " Fruit number 8, a clementine      \n  •••••••                           \n   "
        "                                 \n  ↑/k      up             / filter …\n  ↓/j"
        "      down                     \n  →/l/pgdn next page                \n "
        " ←/h/pgup prev page                \n  g/home   go to start              \n "
        " G/end    go to end                "
    )
    o.append("help_full_via_key")
    o.append(
        "   Fruits                           \n                                    \n "
        " 25 items                          \n                                    \n│"
        " Apple                             \n│ Fruit number 1, a apple           \n   "
        "                                 \n  Apricot                           \n "
        " Fruit number 2, a apricot         \n                                    \n   "
        "                                 \n                                    \n "
        " •••••••••••••                     \n                                    \n "
        " ↑/k      up             / filter …\n  ↓/j      down                     \n "
        " →/l/pgdn next page                \n  ←/h/pgup prev page                \n "
        " g/home   go to start              \n  G/end    go to end                "
    )
    o.append("narrow_height_12")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "  •••••••••••••••••••••••••                       \n                          "
        "                        \n  ↑/k up • ↓/j down • / filter • v select • ? more"
    )
    o.append("narrow_width_24")
    o.append(
        "   Fruits               \n                        \n  25 items              \n"
        "                        \n│ Apple                 \n│ Fruit number 1, a app…\n"
        "                        \n  Apricot               \n  Fruit number 2, a apr…\n"
        "                        \n  Avocado               \n  Fruit number 3, a avo…\n"
        "                        \n  Banana                \n  Fruit number 4, a ban…\n"
        "                        \n                        \n  •••••••               \n"
        "                        \n  ↑/k up • ↓/j down …   "
    )
    o.append("new_without_setsize_25_items")
    o.append(
        "   List                                           \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("no_items_custom_name")
    o.append(
        "   Fruits          \n                   \n  No fruits        \n               "
        "    \nNo fruits.         \n                   \n                   \n         "
        "          \n                   \n  v select • ? more"
    )
    o.append("spinner_left")
    o.append(
        "   Fruits                             ⣾           \n                          "
        "                        \n  5 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  •••                                             \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("spinner_right")
    o.append(
        " Fruits                               ⣾           \n                          "
        "                        \n  5 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  •••                                             \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("status_custom_name_filtered")
    o.append(
        "   Fruits                       \n                                \n  “ch” 0"
        " fruits • 3 filtered    \n                                \nNo fruits.        "
        "              \n                                \n                            "
        "    \n                                \n                                \n "
        " ↑/k up • ↓/j down • / filter …"
    )
    o.append("status_long_filter_truncated")
    o.append(
        "   Fruits                           \n                                    \n "
        " “a very lo…” 0 items • 25 filtered\n                                    \nNo"
        " items.                           \n                                    \n    "
        "                                \n                                    \n      "
        "                              \n                                    \n        "
        "                            \n                                    \n          "
        "                          \n                                    \n            "
        "                        \n                                    \n              "
        "                      \n                                    \n                "
        "                    \n  ↑/k up • ↓/j down • / filter …    "
    )
    o.append("status_message")
    o.append(
        "   Fruits   Added Apple                           \n                          "
        "                        \n  5 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  •••                                             \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("status_message_truncated")
    o.append(
        "   Fruits   A status message f…                   \n                          "
        "                        \n  5 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  •••                                             \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("status_one_item")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  1 item                                          \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "  ↑/k up • ↓/j down • / filter • v select • ? more"
    )
    return o^


def navigation_finite_steps() -> List[String]:
    var o = List[String]()
    o.append("initial")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("up")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("k")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("1")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Apple                   "
        "                        \n  Fruit number 1, a apple                         \n"
        "                                                  \n│ Apricot                 "
        "                        \n│ Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("2")
    o.append("1")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Avocado                 "
        "                        \n│ Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("3")
    o.append("1")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n│ Banana                  "
        "                        \n│ Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("4")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Blackberry              "
        "                        \n│ Fruit number 5, a blackberry                    \n"
        "                                                  \n  Blueberry               "
        "                        \n  Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("5")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Blackberry              "
        "                        \n  Fruit number 5, a blackberry                    \n"
        "                                                  \n│ Blueberry               "
        "                        \n│ Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("l")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("h")
    o.append("unfiltered")
    o.append("")
    o.append("4")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Blackberry              "
        "                        \n│ Fruit number 5, a blackberry                    \n"
        "                                                  \n  Blueberry               "
        "                        \n  Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("G")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("g")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("end")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("home")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    return o^


def navigation_infinite_steps() -> List[String]:
    var o = List[String]()
    o.append("initial")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("up")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("k")
    o.append("unfiltered")
    o.append("")
    o.append("5")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Blackberry              "
        "                        \n  Fruit number 5, a blackberry                    \n"
        "                                                  \n│ Blueberry               "
        "                        \n│ Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("1")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Apple                   "
        "                        \n  Fruit number 1, a apple                         \n"
        "                                                  \n│ Apricot                 "
        "                        \n│ Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("2")
    o.append("1")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Avocado                 "
        "                        \n│ Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("3")
    o.append("1")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n│ Banana                  "
        "                        \n│ Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("4")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Blackberry              "
        "                        \n│ Fruit number 5, a blackberry                    \n"
        "                                                  \n  Blueberry               "
        "                        \n  Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("5")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n  Blackberry              "
        "                        \n  Fruit number 5, a blackberry                    \n"
        "                                                  \n│ Blueberry               "
        "                        \n│ Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("down")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("l")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("h")
    o.append("unfiltered")
    o.append("")
    o.append("4")
    o.append("2")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Blackberry              "
        "                        \n│ Fruit number 5, a blackberry                    \n"
        "                                                  \n  Blueberry               "
        "                        \n  Fruit number 6, a blueberry                     \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("G")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("g")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("end")
    o.append("unfiltered")
    o.append("")
    o.append("6")
    o.append("3")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Cherry                  "
        "                        \n│ Fruit number 7, a cherry                        \n"
        "                                                  \n                          "
        "                        \n                                                  \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("home")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("7")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  7 items                                         \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n                          "
        "                        \n  ••••                                            \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    return o^


def filter_flow_steps() -> List[String]:
    var o = List[String]()
    o.append("initial")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("25")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("/ (start filtering, empty filter)")
    o.append("filtering")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("25")
    o.append(
        "  Filter:                               \n                                    "
        "    \n  25 items                              \n                              "
        "          \n  Apple                                 \n  Fruit number 1, a"
        " apple               \n                                        \n  Apricot    "
        "                           \n  Fruit number 2, a apricot             \n       "
        "                                 \n  Avocado                               \n "
        " Fruit number 3, a avocado             \n                                     "
        "   \n  Banana                                \n  Fruit number 4, a banana     "
        "         \n                                        \n                         "
        "               \n  •••••••                               \n                   "
        "                     \n  esc cancel                            "
    )
    o.append("type a")
    o.append("filtering")
    o.append("a")
    o.append("0")
    o.append("0")
    o.append("14")
    o.append(
        "  Filter: a                             \n                                    "
        "    \n  14 items • 11 filtered                \n                              "
        "          \n  Apple                                 \n  Fruit number 1, a"
        " apple               \n                                        \n  Apricot    "
        "                           \n  Fruit number 2, a apricot             \n       "
        "                                 \n  Avocado                               \n "
        " Fruit number 3, a avocado             \n                                     "
        "   \n  Date                                  \n  Fruit number 11, a date      "
        "         \n                                        \n                         "
        "               \n  •••••••                               \n                   "
        "                     \n  enter apply filter • esc cancel       "
    )
    o.append("type p")
    o.append("filtering")
    o.append("ap")
    o.append("0")
    o.append("0")
    o.append("5")
    o.append(
        "  Filter: ap                            \n                                    "
        "    \n  5 items • 20 filtered                 \n                              "
        "          \n  Apple                                 \n  Fruit number 1, a"
        " apple               \n                                        \n  Apricot    "
        "                           \n  Fruit number 2, a apricot             \n       "
        "                                 \n  Papaya                                \n "
        " Fruit number 25, a papaya             \n                                     "
        "   \n  Grape                                 \n  Fruit number 15, a grape     "
        "         \n                                        \n                         "
        "               \n  ••••                                  \n                   "
        "                     \n  enter apply filter • esc cancel       "
    )
    o.append("down while filtering (AcceptWhileFiltering key)")
    o.append("filter applied")
    o.append("ap")
    o.append("0")
    o.append("0")
    o.append("5")
    o.append(
        "   Fruits                       \n                                \n  “ap” 5"
        " items • 20 filtered    \n                                \n│ Apple           "
        "              \n│ Fruit number 1, a apple       \n                            "
        "    \n  Apricot                       \n  Fruit number 2, a apricot     \n    "
        "                            \n  Papaya                        \n  Fruit number"
        " 25, a papaya     \n                                \n  Grape                 "
        "        \n  Fruit number 15, a grape      \n                                \n"
        "                                \n  ••                            \n          "
        "                      \n  ↑/k up • ↓/j down • / filter …"
    )
    o.append("enter (accept)")
    o.append("filter applied")
    o.append("ap")
    o.append("0")
    o.append("0")
    o.append("5")
    o.append(
        "   Fruits                       \n                                \n  “ap” 5"
        " items • 20 filtered    \n                                \n│ Apple           "
        "              \n│ Fruit number 1, a apple       \n                            "
        "    \n  Apricot                       \n  Fruit number 2, a apricot     \n    "
        "                            \n  Papaya                        \n  Fruit number"
        " 25, a papaya     \n                                \n  Grape                 "
        "        \n  Fruit number 15, a grape      \n                                \n"
        "                                \n  ••                            \n          "
        "                      \n  ↑/k up • ↓/j down • / filter …"
    )
    o.append("down")
    o.append("filter applied")
    o.append("ap")
    o.append("1")
    o.append("0")
    o.append("5")
    o.append(
        "   Fruits                       \n                                \n  “ap” 5"
        " items • 20 filtered    \n                                \n  Apple           "
        "              \n  Fruit number 1, a apple       \n                            "
        "    \n│ Apricot                       \n│ Fruit number 2, a apricot     \n    "
        "                            \n  Papaya                        \n  Fruit number"
        " 25, a papaya     \n                                \n  Grape                 "
        "        \n  Fruit number 15, a grape      \n                                \n"
        "                                \n  ••                            \n          "
        "                      \n  ↑/k up • ↓/j down • / filter …"
    )
    o.append("esc (clear filter)")
    o.append("unfiltered")
    o.append("")
    o.append("1")
    o.append("0")
    o.append("25")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n  Apple                   "
        "                        \n  Fruit number 1, a apple                         \n"
        "                                                  \n│ Apricot                 "
        "                        \n│ Fruit number 2, a apricot                       \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("/ zzq")
    o.append("filtering")
    o.append("zzq")
    o.append("0")
    o.append("0")
    o.append("0")
    o.append(
        "  Filter: zzq                           \n                                    "
        "    \n  Nothing matched • 25 filtered         \n                              "
        "          \n                                        \n                        "
        "                \n                                        \n                  "
        "                      \n                                        \n            "
        "                            \n                                        \n      "
        "                                  \n                                        \n"
        "                                        \n                                    "
        "    \n                                        \n                              "
        "          \n                                        \n                        "
        "                \n  enter apply filter • esc cancel       "
    )
    o.append("enter with no matches (resets)")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("25")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    o.append("/ esc (cancel)")
    o.append("unfiltered")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("25")
    o.append(
        "   Fruits                                         \n                          "
        "                        \n  25 items                                        \n"
        "                                                  \n│ Apple                   "
        "                        \n│ Fruit number 1, a apple                         \n"
        "                                                  \n  Apricot                 "
        "                        \n  Fruit number 2, a apricot                       \n"
        "                                                  \n  Avocado                 "
        "                        \n  Fruit number 3, a avocado                       \n"
        "                                                  \n  Banana                  "
        "                        \n  Fruit number 4, a banana                        \n"
        "                                                  \n                          "
        "                        \n  •••••••                                         \n"
        "                                                  \n  ↑/k up • ↓/j down • /"
        " filter • v select • ? more"
    )
    return o^
