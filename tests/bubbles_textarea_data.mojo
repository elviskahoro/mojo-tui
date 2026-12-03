"""GENERATED FILE - do not edit by hand.

Textinput goldens (tests/goldens/bubbles/textarea, bubbles@1deada9, D16).
Regenerate with `python3 -I tools/bubbles/gen_textarea_data.py`."""

from std.collections import List


def edit_word_case_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("hello big world")')
    o.append("hello big world")
    o.append("0")
    o.append("15")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 hello big world         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("home")
    o.append("hello big world")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 hello big world         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+u")
    o.append("HELLO big world")
    o.append("0")
    o.append("5")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 HELLO big world         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+l")
    o.append("HELLO big world")
    o.append("0")
    o.append("9")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 HELLO big world         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+c")
    o.append("HELLO big World")
    o.append("0")
    o.append("15")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 HELLO big World         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+c")
    o.append("HELLO big World")
    o.append("0")
    o.append("15")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 HELLO big World         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def edit_transpose_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("abcd")')
    o.append("abcd")
    o.append("0")
    o.append("4")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 abcd                    \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+t")
    o.append("abdc")
    o.append("0")
    o.append("4")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 abdc                    \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+t")
    o.append("abcd")
    o.append("0")
    o.append("4")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 abcd                    \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("home")
    o.append("abcd")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 abcd                    \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("right")
    o.append("abcd")
    o.append("0")
    o.append("1")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 abcd                    \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+t")
    o.append("bacd")
    o.append("0")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 bacd                    \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def edit_delete_merge_lines_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("one\\ntwo\\nthree")')
    o.append("one\ntwo\nthree")
    o.append("2")
    o.append("5")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 two                     \n┃   3 three   "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("up")
    o.append("one\ntwo\nthree")
    o.append("1")
    o.append("3")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 two                     \n┃   3 three   "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("home")
    o.append("one\ntwo\nthree")
    o.append("1")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 two                     \n┃   3 three   "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("backspace")
    o.append("onetwo\nthree")
    o.append("0")
    o.append("3")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 onetwo                  \n┃   2 three                   \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+e")
    o.append("onetwo\nthree")
    o.append("0")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 onetwo                  \n┃   2 three                   \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("delete")
    o.append("onetwothree")
    o.append("0")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 onetwothree             \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+k")
    o.append("onetwo")
    o.append("0")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 onetwo                  \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+k")
    o.append("onetwo")
    o.append("0")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 onetwo                  \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def edit_delete_before_cursor_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("one\\ntwo words")')
    o.append("one\ntwo words")
    o.append("1")
    o.append("9")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 two words               \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("left")
    o.append("one\ntwo words")
    o.append("1")
    o.append("8")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 two words               \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("left")
    o.append("one\ntwo words")
    o.append("1")
    o.append("7")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 two words               \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+u")
    o.append("one\nds")
    o.append("1")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 one                     \n┃   2 ds                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+u")
    o.append("oneds")
    o.append("0")
    o.append("3")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 oneds                   \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def edit_word_delete_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("alpha beta  gamma\\ndelta")')
    o.append("alpha beta  gamma\ndelta")
    o.append("1")
    o.append("5")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 alpha beta  gamma       \n┃   2 delta                   \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+backspace")
    o.append("alpha beta  gamma\n")
    o.append("1")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 alpha beta  gamma       \n┃   2                         \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+w")
    o.append("alpha beta  gamma")
    o.append("0")
    o.append("17")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 alpha beta  gamma       \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+w")
    o.append("alpha beta  ")
    o.append("0")
    o.append("12")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 alpha beta              \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+w")
    o.append("alpha ")
    o.append("0")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 alpha                   \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+<")
    o.append("alpha ")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 alpha                   \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+d")
    o.append(" ")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1                         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+delete")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1                         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def edit_word_motion_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("  lead  words\\n  next")')
    o.append("  lead  words\n  next")
    o.append("1")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+<")
    o.append("  lead  words\n  next")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+right")
    o.append("  lead  words\n  next")
    o.append("0")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+right")
    o.append("  lead  words\n  next")
    o.append("0")
    o.append("13")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+right")
    o.append("  lead  words\n  next")
    o.append("1")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+left")
    o.append("  lead  words\n  next")
    o.append("1")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+left")
    o.append("  lead  words\n  next")
    o.append("0")
    o.append("8")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+left")
    o.append("  lead  words\n  next")
    o.append("0")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+left")
    o.append("  lead  words\n  next")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("ctrl+end")
    o.append("  lead  words\n  next")
    o.append("1")
    o.append("6")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1   lead  words           \n┃   2   next                  \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def edit_vertical_memory_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("a long first line\\nab\\nanother long line")')
    o.append("a long first line\nab\nanother long line")
    o.append("2")
    o.append("17")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    o.append("alt+<")
    o.append("a long first line\nab\nanother long line")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    o.append("ctrl+e")
    o.append("a long first line\nab\nanother long line")
    o.append("0")
    o.append("17")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    o.append("down")
    o.append("a long first line\nab\nanother long line")
    o.append("1")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    o.append("down")
    o.append("a long first line\nab\nanother long line")
    o.append("2")
    o.append("17")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    o.append("up")
    o.append("a long first line\nab\nanother long line")
    o.append("1")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    o.append("up")
    o.append("a long first line\nab\nanother long line")
    o.append("0")
    o.append("17")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 a long first line       \n┃   2 ab                      \n┃   3 another"
        " long line       \n┃                             \n┃                          "
        "   \n┃                             "
    )
    return o^


def edit_char_wrap_across_lines_steps() -> List[String]:
    var o = List[String]()
    o.append('SetValue("ab\\ncd")')
    o.append("ab\ncd")
    o.append("1")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("alt+<")
    o.append("ab\ncd")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("right")
    o.append("ab\ncd")
    o.append("0")
    o.append("1")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("right")
    o.append("ab\ncd")
    o.append("0")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("right")
    o.append("ab\ncd")
    o.append("1")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("left")
    o.append("ab\ncd")
    o.append("0")
    o.append("2")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("left")
    o.append("ab\ncd")
    o.append("0")
    o.append("1")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("left")
    o.append("ab\ncd")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 ab                      \n┃   2 cd                      \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    return o^


def insert_sanitize_limit_steps() -> List[String]:
    var o = List[String]()
    o.append("New")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1                         \n┃                             \n┃             "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("InsertString with tab, CRLF, ESC, invalid UTF-8")
    o.append("tab    here\n\nescok")
    o.append("2")
    o.append("5")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 tab    here             \n┃   2                         \n┃   3 escok   "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("CharLimit=20 InsertString 16 runes")
    o.append("tab    here\n\nescok01")
    o.append("2")
    o.append("7")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 tab    here             \n┃   2                         \n┃   3 escok01 "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("InsertRune at limit")
    o.append("tab    here\n\nescok01")
    o.append("2")
    o.append("7")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 tab    here             \n┃   2                         \n┃   3 escok01 "
        "                \n┃                             \n┃                           "
        "  \n┃                             "
    )
    o.append("SetValue emoji (Length counts cells)")
    o.append("😀👍🏽 emoji")
    o.append("0")
    o.append("9")
    o.append("6")
    o.append("0")
    o.append(
        "┃   1 😀👍🏽 emoji              \n┃                             \n┃              "
        "               \n┃                             \n┃                            "
        " \n┃                             "
    )
    return o^


def dynamic_height_steps() -> List[String]:
    var o = List[String]()
    o.append("DynamicHeight MinHeight=2 MaxHeight=5")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("2")
    o.append("0")
    o.append("┃  1                \n┃                   ")
    o.append("a")
    o.append("a")
    o.append("0")
    o.append("1")
    o.append("2")
    o.append("0")
    o.append("┃  1 a              \n┃                   ")
    o.append("enter")
    o.append("a\n")
    o.append("1")
    o.append("0")
    o.append("2")
    o.append("0")
    o.append("┃  1 a              \n┃  2                ")
    o.append("b")
    o.append("a\nb")
    o.append("1")
    o.append("1")
    o.append("2")
    o.append("0")
    o.append("┃  1 a              \n┃  2 b              ")
    o.append("enter")
    o.append("a\nb\n")
    o.append("2")
    o.append("0")
    o.append("3")
    o.append("0")
    o.append("┃  1 a              \n┃  2 b              \n┃  3                ")
    o.append("c")
    o.append("a\nb\nc")
    o.append("2")
    o.append("1")
    o.append("3")
    o.append("0")
    o.append("┃  1 a              \n┃  2 b              \n┃  3 c              ")
    o.append("enter")
    o.append("a\nb\nc\n")
    o.append("3")
    o.append("0")
    o.append("4")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4        "
        "        "
    )
    o.append("d")
    o.append("a\nb\nc\nd")
    o.append("3")
    o.append("1")
    o.append("4")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4 d      "
        "        "
    )
    o.append("enter")
    o.append("a\nb\nc\nd\n")
    o.append("4")
    o.append("0")
    o.append("5")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4 d      "
        "        \n┃  5                "
    )
    o.append("e")
    o.append("a\nb\nc\nd\ne")
    o.append("4")
    o.append("1")
    o.append("5")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4 d      "
        "        \n┃  5 e              "
    )
    o.append("enter")
    o.append("a\nb\nc\nd\ne")
    o.append("4")
    o.append("1")
    o.append("5")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4 d      "
        "        \n┃  5 e              "
    )
    o.append("f")
    o.append("a\nb\nc\nd\nef")
    o.append("4")
    o.append("2")
    o.append("5")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4 d      "
        "        \n┃  5 ef             "
    )
    o.append("paste long tail")
    o.append("a\nb\nc\nd\nef a long pasted tail that soft wraps")
    o.append("4")
    o.append("37")
    o.append("5")
    o.append("3")
    o.append(
        "┃  4 d              \n┃  5 ef a long      \n┃    pasted tail    \n┃    that"
        " soft      \n┃    wraps          "
    )
    o.append("ctrl+u backspace")
    o.append("a\nb\nc\nd")
    o.append("3")
    o.append("1")
    o.append("4")
    o.append("0")
    o.append(
        "┃  1 a              \n┃  2 b              \n┃  3 c              \n┃  4 d      "
        "        "
    )
    o.append("ctrl+u backspace")
    o.append("a\nb\nc")
    o.append("2")
    o.append("1")
    o.append("3")
    o.append("0")
    o.append("┃  1 a              \n┃  2 b              \n┃  3 c              ")
    o.append("ctrl+u backspace")
    o.append("a\nb")
    o.append("1")
    o.append("1")
    o.append("2")
    o.append("0")
    o.append("┃  1 a              \n┃  2 b              ")
    o.append("ctrl+u backspace")
    o.append("a")
    o.append("0")
    o.append("1")
    o.append("2")
    o.append("0")
    o.append("┃  1 a              \n┃                   ")
    return o^


def max_content_height_steps() -> List[String]:
    var o = List[String]()
    o.append("MaxHeight=3 MaxContentHeight=4")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("1")
    o.append("0")
    o.append("┃           ")
    o.append('"1"')
    o.append("1")
    o.append("0")
    o.append("1")
    o.append("1")
    o.append("0")
    o.append("┃ 1         ")
    o.append('"enter"')
    o.append("1\n")
    o.append("1")
    o.append("0")
    o.append("2")
    o.append("0")
    o.append("┃ 1         \n┃           ")
    o.append('"2"')
    o.append("1\n2")
    o.append("1")
    o.append("1")
    o.append("2")
    o.append("0")
    o.append("┃ 1         \n┃ 2         ")
    o.append('"enter"')
    o.append("1\n2\n")
    o.append("2")
    o.append("0")
    o.append("3")
    o.append("0")
    o.append("┃ 1         \n┃ 2         \n┃           ")
    o.append('"3"')
    o.append("1\n2\n3")
    o.append("2")
    o.append("1")
    o.append("3")
    o.append("0")
    o.append("┃ 1         \n┃ 2         \n┃ 3         ")
    o.append('"enter"')
    o.append("1\n2\n3\n")
    o.append("3")
    o.append("0")
    o.append("3")
    o.append("1")
    o.append("┃ 2         \n┃ 3         \n┃           ")
    o.append('"4"')
    o.append("1\n2\n3\n")
    o.append("3")
    o.append("0")
    o.append("3")
    o.append("1")
    o.append("┃ 2         \n┃ 3         \n┃           ")
    o.append('"enter"')
    o.append("1\n2\n3\n")
    o.append("3")
    o.append("0")
    o.append("3")
    o.append("1")
    o.append("┃ 2         \n┃ 3         \n┃           ")
    o.append('"5"')
    o.append("1\n2\n3\n")
    o.append("3")
    o.append("0")
    o.append("3")
    o.append("1")
    o.append("┃ 2         \n┃ 3         \n┃           ")
    o.append('"x\\ny\\nz"')
    o.append("1\n2\n3\n")
    o.append("3")
    o.append("0")
    o.append("3")
    o.append("1")
    o.append("┃ 2         \n┃ 3         \n┃           ")
    return o^


def plain_views() -> List[String]:
    var o = List[String]()
    o.append("placeholder_wrapped_blurred")
    o.append(
        "┃   1 Write a message,  \n┃     it will wrap over \n┃     several rows of  "
        " \n┃     the area          "
    )
    o.append("placeholder_wrapped_focused")
    o.append(
        "┃   1 Write a message,  \n┃     it will wrap over \n┃     several rows of  "
        " \n┃     the area          "
    )
    return o^


def selection_keys_steps() -> List[String]:
    var o = List[String]()
    o.append("MoveToBegin")
    o.append("hello world\nsecond line\nthird")
    o.append("0")
    o.append("0")
    o.append("")
    o.append("shift+right")
    o.append("hello world\nsecond line\nthird")
    o.append("0")
    o.append("1")
    o.append("h")
    o.append("shift+right")
    o.append("hello world\nsecond line\nthird")
    o.append("0")
    o.append("2")
    o.append("he")
    o.append("shift+right")
    o.append("hello world\nsecond line\nthird")
    o.append("0")
    o.append("3")
    o.append("hel")
    o.append("ctrl+shift+right")
    o.append("hello world\nsecond line\nthird")
    o.append("0")
    o.append("5")
    o.append("hello")
    o.append("shift+down")
    o.append("hello world\nsecond line\nthird")
    o.append("1")
    o.append("5")
    o.append("hello world\nsecon")
    o.append("shift+down")
    o.append("hello world\nsecond line\nthird")
    o.append("2")
    o.append("5")
    o.append("hello world\nsecond line\nthird")
    o.append("shift+left")
    o.append("hello world\nsecond line\nthird")
    o.append("2")
    o.append("4")
    o.append("hello world\nsecond line\nthir")
    o.append("type X replaces selection")
    o.append("Xd")
    o.append("0")
    o.append("1")
    o.append("")
    o.append("ctrl+g select all")
    o.append("Xd")
    o.append("0")
    o.append("1")
    o.append("Xd")
    o.append("backspace deletes selection")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("")
    return o^
