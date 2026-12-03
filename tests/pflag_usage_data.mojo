"""GENERATED FILE - do not edit by hand.

Usage-formatting goldens for the pflag usage tests
(tests/goldens/pflag/usage, spf13/pflag@d77ebfa, decision D16).
Regenerate with `python3 -I tools/pflag/gen_usage_data.py`."""

from std.collections import List


def usage_cases() -> List[String]:
    var o = List[String]()
    o.append("deprecated_in_docs")
    o.append("1")
    o.append("1")
    o.append("bool")
    o.append("badflag")
    o.append("")
    o.append("true")
    o.append("always true")
    o.append("0")
    o.append("use --good-flag instead")
    o.append("")
    o.append("1")
    o.append("0")
    o.append("")
    o.append("deprecated_shorthand_in_docs")
    o.append("1")
    o.append("1")
    o.append("bool")
    o.append("noshorthandflag")
    o.append("n")
    o.append("true")
    o.append("always true")
    o.append("0")
    o.append("")
    o.append("use --noshorthandflag instead")
    o.append("1")
    o.append("0")
    o.append("      --noshorthandflag[=true|false]   always true (default true)\n")
    o.append("hidden_flag_in_usage")
    o.append("1")
    o.append("1")
    o.append("bool")
    o.append("secretFlag")
    o.append("")
    o.append("true")
    o.append("shhh")
    o.append("1")
    o.append("")
    o.append("")
    o.append("1")
    o.append("0")
    o.append("")
    o.append("long_prefix")
    o.append("1")
    o.append("2")
    o.append("stringToString")
    o.append("an-extremely-long-flag-name-for-indent")
    o.append("x")
    o.append("")
    o.append(
        "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor"
        " incididunt ut labore et dolore magna aliqua."
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("b")
    o.append("")
    o.append("")
    o.append(
        "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor"
        " incididunt ut labore et dolore magna aliqua."
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("7")
    o.append("0")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   Lorem ipsum"
        " dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt"
        " ut labore et dolore magna aliqua. (default [])\n      --b[=true|false]       "
        "                                   Lorem ipsum dolor sit amet, consectetur"
        " adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna"
        " aliqua.\n"
    )
    o.append("40")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   \n            "
        "    Lorem ipsum dolor\n                sit amet,\n               "
        " consectetur\n                adipiscing elit,\n                sed do"
        " eiusmod\n                tempor incididunt\n                ut labore et\n   "
        "             dolore magna\n                aliqua. (default [])\n     "
        " --b[=true|false]                                          \n               "
        " Lorem ipsum dolor\n                sit amet,\n                consectetur\n  "
        "              adipiscing elit,\n                sed do eiusmod\n              "
        "  tempor incididunt\n                ut labore et\n                dolore"
        " magna aliqua.\n"
    )
    o.append("50")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   \n            "
        "    Lorem ipsum dolor sit amet,\n                consectetur adipiscing"
        " elit,\n                sed do eiusmod tempor\n                incididunt ut"
        " labore et\n                dolore magna aliqua. (default [])\n     "
        " --b[=true|false]                                          \n               "
        " Lorem ipsum dolor sit amet,\n                consectetur adipiscing elit,\n  "
        "              sed do eiusmod tempor\n                incididunt ut labore et\n"
        "                dolore magna aliqua.\n"
    )
    o.append("60")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   \n            "
        "    Lorem ipsum dolor sit amet,\n                consectetur adipiscing elit,"
        " sed do\n                eiusmod tempor incididunt ut labore et\n             "
        "   dolore magna aliqua. (default [])\n      --b[=true|false]                  "
        "                        \n                Lorem ipsum dolor sit amet,\n       "
        "         consectetur adipiscing elit, sed do\n                eiusmod tempor"
        " incididunt ut labore et\n                dolore magna aliqua.\n"
    )
    o.append("64")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   \n            "
        "    Lorem ipsum dolor sit amet, consectetur\n                adipiscing elit,"
        " sed do eiusmod tempor\n                incididunt ut labore et dolore magna\n"
        "                aliqua. (default [])\n      --b[=true|false]                  "
        "                        \n                Lorem ipsum dolor sit amet,"
        " consectetur\n                adipiscing elit, sed do eiusmod tempor\n        "
        "        incididunt ut labore et dolore magna aliqua.\n"
    )
    o.append("70")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   \n            "
        "    Lorem ipsum dolor sit amet, consectetur\n                adipiscing elit,"
        " sed do eiusmod tempor\n                incididunt ut labore et dolore magna"
        " aliqua.\n                (default [])\n      --b[=true|false]                "
        "                          \n                Lorem ipsum dolor sit amet,"
        " consectetur\n                adipiscing elit, sed do eiusmod tempor\n        "
        "        incididunt ut labore et dolore magna aliqua.\n"
    )
    o.append("80")
    o.append(
        "  -x, --an-extremely-long-flag-name-for-indent stringToString   \n            "
        "    Lorem ipsum dolor sit amet, consectetur adipiscing elit,\n               "
        " sed do eiusmod tempor incididunt ut labore et dolore magna\n               "
        " aliqua. (default [])\n      --b[=true|false]                                 "
        "         \n                Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit,\n                sed do eiusmod tempor incididunt ut labore et dolore"
        " magna\n                aliqua.\n"
    )
    o.append("print_usage")
    o.append("1")
    o.append("4")
    o.append("bool")
    o.append("long-form")
    o.append("")
    o.append("")
    o.append("Some description")
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("long-form2")
    o.append("")
    o.append("")
    o.append("Some description\n  with multiline")
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("long-name")
    o.append("s")
    o.append("")
    o.append("Some description")
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("long-name2")
    o.append("t")
    o.append("")
    o.append("Some description with\n  multiline")
    o.append("0")
    o.append("")
    o.append("")
    o.append("9")
    o.append("0")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description with\n                          "
        "          multiline\n"
    )
    o.append("10")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description with\n                          "
        "          multiline\n"
    )
    o.append("20")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description with\n                          "
        "          multiline\n"
    )
    o.append("30")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description with\n                          "
        "          multiline\n"
    )
    o.append("40")
    o.append(
        "      --long-form[=true|false]    \n                Some description\n     "
        " --long-form2[=true|false]   \n                Some description\n             "
        "     with multiline\n  -s, --long-name[=true|false]    \n                Some"
        " description\n  -t, --long-name2[=true|false]   \n                Some"
        " description\n                with\n                  multiline\n"
    )
    o.append("50")
    o.append(
        "      --long-form[=true|false]    \n                Some description\n     "
        " --long-form2[=true|false]   \n                Some description\n             "
        "     with multiline\n  -s, --long-name[=true|false]    \n                Some"
        " description\n  -t, --long-name2[=true|false]   \n                Some"
        " description with\n                  multiline\n"
    )
    o.append("60")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description\n                               "
        "   with\n                                    multiline\n"
    )
    o.append("80")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description with\n                          "
        "          multiline\n"
    )
    o.append("120")
    o.append(
        "      --long-form[=true|false]    Some description\n     "
        " --long-form2[=true|false]   Some description\n                               "
        "     with multiline\n  -s, --long-name[=true|false]    Some description\n  -t,"
        " --long-name2[=true|false]   Some description with\n                          "
        "          multiline\n"
    )
    o.append("print_usage_2")
    o.append("1")
    o.append("7")
    o.append("bool")
    o.append("long-form")
    o.append("")
    o.append("")
    o.append("Some description")
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("long-form2")
    o.append("")
    o.append("")
    o.append("Some description\n  with multiline")
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("long-name")
    o.append("s")
    o.append("")
    o.append("Some description")
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("long-name2")
    o.append("t")
    o.append("")
    o.append("Some description with\n  multiline")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("some-very-long-arg")
    o.append("l")
    o.append("test")
    o.append("Some very long description having break the limit")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("other-very-long-arg")
    o.append("o")
    o.append("long-default-value")
    o.append("Some very long description having break the limit")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("some-very-long-arg2")
    o.append("")
    o.append("very long default value")
    o.append("Some very long description\nwith line break\nmultiple")
    o.append("0")
    o.append("")
    o.append("")
    o.append("9")
    o.append("0")
    o.append(
        "      --long-form[=true|false]       Some description\n     "
        " --long-form2[=true|false]      Some description\n                            "
        "           with multiline\n  -s, --long-name[=true|false]       Some"
        " description\n  -t, --long-name2[=true|false]      Some description with\n    "
        "                                   multiline\n  -o, --other-very-long-arg"
        " string   Some very long description having break the limit (default"
        ' "long-default-value")\n  -l, --some-very-long-arg string    Some very long'
        ' description having break the limit (default "test")\n     '
        " --some-very-long-arg2 string   Some very long description\n                  "
        "                   with line break\n                                    "
        ' multiple (default "very long default value")\n'
    )
    o.append("10")
    o.append(
        "      --long-form[=true|false]       Some description\n     "
        " --long-form2[=true|false]      Some description\n                            "
        "           with multiline\n  -s, --long-name[=true|false]       Some"
        " description\n  -t, --long-name2[=true|false]      Some description with\n    "
        "                                   multiline\n  -o, --other-very-long-arg"
        " string   Some very long description having break the limit (default"
        ' "long-default-value")\n  -l, --some-very-long-arg string    Some very long'
        ' description having break the limit (default "test")\n     '
        " --some-very-long-arg2 string   Some very long description\n                  "
        "                   with line break\n                                    "
        ' multiple (default "very long default value")\n'
    )
    o.append("20")
    o.append(
        "      --long-form[=true|false]       Some description\n     "
        " --long-form2[=true|false]      Some description\n                            "
        "           with multiline\n  -s, --long-name[=true|false]       Some"
        " description\n  -t, --long-name2[=true|false]      Some description with\n    "
        "                                   multiline\n  -o, --other-very-long-arg"
        " string   Some very long description having break the limit (default"
        ' "long-default-value")\n  -l, --some-very-long-arg string    Some very long'
        ' description having break the limit (default "test")\n     '
        " --some-very-long-arg2 string   Some very long description\n                  "
        "                   with line break\n                                    "
        ' multiple (default "very long default value")\n'
    )
    o.append("30")
    o.append(
        "      --long-form[=true|false]       Some description\n     "
        " --long-form2[=true|false]      Some description\n                            "
        "           with multiline\n  -s, --long-name[=true|false]       Some"
        " description\n  -t, --long-name2[=true|false]      Some description with\n    "
        "                                   multiline\n  -o, --other-very-long-arg"
        " string   Some very long description having break the limit (default"
        ' "long-default-value")\n  -l, --some-very-long-arg string    Some very long'
        ' description having break the limit (default "test")\n     '
        " --some-very-long-arg2 string   Some very long description\n                  "
        "                   with line break\n                                    "
        ' multiple (default "very long default value")\n'
    )
    o.append("40")
    o.append(
        "      --long-form[=true|false]       \n                Some description\n     "
        " --long-form2[=true|false]      \n                Some description\n          "
        "        with multiline\n  -s, --long-name[=true|false]       \n               "
        " Some description\n  -t, --long-name2[=true|false]      \n                Some"
        " description\n                with\n                  multiline\n  -o,"
        " --other-very-long-arg string   \n                Some very long\n            "
        "    description having\n                break the limit\n               "
        ' (default\n                "long-default-value")\n  -l, --some-very-long-arg'
        " string    \n                Some very long\n                description"
        ' having\n                break the limit\n                (default "test")\n  '
        "    --some-very-long-arg2 string   \n                Some very long\n         "
        "       description\n                with line break\n                multiple"
        ' (default\n                "very long default\n                value")\n'
    )
    o.append("50")
    o.append(
        "      --long-form[=true|false]       \n                Some description\n     "
        " --long-form2[=true|false]      \n                Some description\n          "
        "        with multiline\n  -s, --long-name[=true|false]       \n               "
        " Some description\n  -t, --long-name2[=true|false]      \n                Some"
        " description with\n                  multiline\n  -o, --other-very-long-arg"
        " string   \n                Some very long description\n                having"
        ' break the limit\n                (default "long-default-value")\n  -l,'
        " --some-very-long-arg string    \n                Some very long description\n"
        '                having break the limit\n                (default "test")\n    '
        "  --some-very-long-arg2 string   \n                Some very long"
        " description\n                with line break\n                multiple"
        ' (default "very long\n                default value")\n'
    )
    o.append("60")
    o.append(
        "      --long-form[=true|false]       \n                Some description\n     "
        " --long-form2[=true|false]      \n                Some description\n          "
        "        with multiline\n  -s, --long-name[=true|false]       \n               "
        " Some description\n  -t, --long-name2[=true|false]      \n                Some"
        " description with\n                  multiline\n  -o, --other-very-long-arg"
        " string   \n                Some very long description having\n               "
        ' break the limit (default\n                "long-default-value")\n  -l,'
        " --some-very-long-arg string    \n                Some very long description"
        ' having\n                break the limit (default "test")\n     '
        " --some-very-long-arg2 string   \n                Some very long description\n"
        '                with line break\n                multiple (default "very long'
        ' default\n                value")\n'
    )
    o.append("80")
    o.append(
        "      --long-form[=true|false]       Some description\n     "
        " --long-form2[=true|false]      Some description\n                            "
        "           with multiline\n  -s, --long-name[=true|false]       Some"
        " description\n  -t, --long-name2[=true|false]      Some description with\n    "
        "                                   multiline\n  -o, --other-very-long-arg"
        " string   Some very long description having\n                                 "
        "    break the limit (default\n                                    "
        ' "long-default-value")\n  -l, --some-very-long-arg string    Some very long'
        " description having\n                                     break the limit"
        ' (default "test")\n      --some-very-long-arg2 string   Some very long'
        " description\n                                     with line break\n          "
        '                           multiple (default "very long default\n             '
        '                        value")\n'
    )
    o.append("120")
    o.append(
        "      --long-form[=true|false]       Some description\n     "
        " --long-form2[=true|false]      Some description\n                            "
        "           with multiline\n  -s, --long-name[=true|false]       Some"
        " description\n  -t, --long-name2[=true|false]      Some description with\n    "
        "                                   multiline\n  -o, --other-very-long-arg"
        " string   Some very long description having break the limit (default"
        ' "long-default-value")\n  -l, --some-very-long-arg string    Some very long'
        ' description having break the limit (default "test")\n     '
        " --some-very-long-arg2 string   Some very long description\n                  "
        "                   with line break\n                                    "
        ' multiple (default "very long default value")\n'
    )
    o.append("sorted_order")
    o.append("1")
    o.append("3")
    o.append("bool")
    o.append("zeta")
    o.append("z")
    o.append("")
    o.append("zeta usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("int")
    o.append("alpha")
    o.append("")
    o.append("")
    o.append("alpha usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("Mid")
    o.append("m")
    o.append("")
    o.append("Mid usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("1")
    o.append("0")
    o.append(
        "  -m, --Mid string          Mid usage\n      --alpha int           alpha"
        " usage\n  -z, --zeta[=true|false]   zeta usage\n"
    )
    o.append("string_default_quoting")
    o.append("0")
    o.append("8")
    o.append("string")
    o.append("q1")
    o.append("")
    o.append('a"b')
    o.append("q1 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q2")
    o.append("")
    o.append("tab\t")
    o.append("q2 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q3")
    o.append("")
    o.append("é")
    o.append("q3 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q4")
    o.append("")
    o.append("\x01")
    o.append("q4 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q6")
    o.append("")
    o.append("line\nbreak")
    o.append("q6 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q7")
    o.append("")
    o.append(" ")
    o.append("q7 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q8")
    o.append("")
    o.append("😀")
    o.append("q8 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("q9")
    o.append("")
    o.append(" ")
    o.append("q9 usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("1")
    o.append("0")
    o.append(
        '      --q1 string   q1 usage (default "a\\"b")\n      --q2 string   q2 usage'
        ' (default "tab\\t")\n      --q3 string   q3 usage (default "é")\n      --q4'
        ' string   q4 usage (default "\\x01")\n      --q6 string   q6 usage (default'
        ' "line\\nbreak")\n      --q7 string   q7 usage (default "\\u2028")\n      --q8'
        ' string   q8 usage (default "😀")\n      --q9 string   q9 usage (default'
        ' "\\u00a0")\n'
    )
    o.append("too_narrow_multiline")
    o.append("1")
    o.append("1")
    o.append("string")
    o.append("name")
    o.append("")
    o.append("")
    o.append("first line\nsecond line")
    o.append("0")
    o.append("")
    o.append("")
    o.append("9")
    o.append("0")
    o.append("      --name string   first line\n                      second line\n")
    o.append("10")
    o.append("      --name string   first line\n                      second line\n")
    o.append("20")
    o.append("      --name string   first line\n                      second line\n")
    o.append("30")
    o.append("      --name string   first line\n                      second line\n")
    o.append("40")
    o.append(
        "      --name string   \n                first line\n                second"
        " line\n"
    )
    o.append("50")
    o.append("      --name string   first line\n                      second line\n")
    o.append("60")
    o.append("      --name string   first line\n                      second line\n")
    o.append("80")
    o.append("      --name string   first line\n                      second line\n")
    o.append("120")
    o.append("      --name string   first line\n                      second line\n")
    o.append("unbreakable_word")
    o.append("1")
    o.append("1")
    o.append("string")
    o.append("mount")
    o.append("")
    o.append("")
    o.append(
        "a mount specification e.g. 'type=bind,source=/opt,destination=/hostopt'. The"
        " rest of this description is never wrapped."
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("9")
    o.append("0")
    o.append(
        "      --mount string   a mount specification e.g."
        " 'type=bind,source=/opt,destination=/hostopt'. The rest of this description is"
        " never wrapped.\n"
    )
    o.append("10")
    o.append(
        "      --mount string   a mount specification e.g."
        " 'type=bind,source=/opt,destination=/hostopt'. The rest of this description is"
        " never wrapped.\n"
    )
    o.append("20")
    o.append(
        "      --mount string   a mount specification e.g."
        " 'type=bind,source=/opt,destination=/hostopt'. The rest of this description is"
        " never wrapped.\n"
    )
    o.append("30")
    o.append(
        "      --mount string   a mount specification e.g."
        " 'type=bind,source=/opt,destination=/hostopt'. The rest of this description is"
        " never wrapped.\n"
    )
    o.append("40")
    o.append(
        "      --mount string   \n                a mount\n               "
        " specification e.g.\n               "
        " 'type=bind,source=/opt,destination=/hostopt'.\n                The rest of"
        " this\n                description is\n                never wrapped.\n"
    )
    o.append("50")
    o.append(
        "      --mount string   a mount specification\n                       e.g.\n   "
        "                    'type=bind,source=/opt,destination=/hostopt'.\n           "
        "            The rest of this\n                       description is never\n   "
        "                    wrapped.\n"
    )
    o.append("60")
    o.append(
        "      --mount string   a mount specification e.g.\n                      "
        " 'type=bind,source=/opt,destination=/hostopt'.\n                       The"
        " rest of this description is\n                       never wrapped.\n"
    )
    o.append("80")
    o.append(
        "      --mount string   a mount specification e.g.\n                      "
        " 'type=bind,source=/opt,destination=/hostopt'. The\n                      "
        " rest of this description is never wrapped.\n"
    )
    o.append("120")
    o.append(
        "      --mount string   a mount specification e.g."
        " 'type=bind,source=/opt,destination=/hostopt'. The rest of this\n             "
        "          description is never wrapped.\n"
    )
    o.append("unhidden_deprecated_in_docs")
    o.append("1")
    o.append("1")
    o.append("bool")
    o.append("badflag")
    o.append("")
    o.append("true")
    o.append("always true")
    o.append("0")
    o.append("use --good-flag instead")
    o.append("")
    o.append("1")
    o.append("0")
    o.append(
        "      --badflag[=true|false]   always true (default true) (DEPRECATED: use"
        " --good-flag instead)\n"
    )
    o.append("unsorted_order")
    o.append("0")
    o.append("3")
    o.append("bool")
    o.append("zeta")
    o.append("z")
    o.append("")
    o.append("zeta usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("int")
    o.append("alpha")
    o.append("")
    o.append("")
    o.append("alpha usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("Mid")
    o.append("m")
    o.append("")
    o.append("Mid usage")
    o.append("0")
    o.append("")
    o.append("")
    o.append("1")
    o.append("0")
    o.append(
        "  -z, --zeta[=true|false]   zeta usage\n      --alpha int           alpha"
        " usage\n  -m, --Mid string          Mid usage\n"
    )
    o.append("wrapping")
    o.append("0")
    o.append("10")
    o.append("string")
    o.append("a")
    o.append("a")
    o.append("")
    o.append(
        "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor"
        " incididunt ut labore et dolore magna aliqua."
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("bb")
    o.append("")
    o.append("default with spaces")
    o.append(
        "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor"
        " incididunt ut labore et dolore magna aliqua.\nSecond paragraph line.\n\nAfter"
        " blank line."
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("bool")
    o.append("c")
    o.append("")
    o.append("")
    o.append("tab\tseparated\twords that go on and on and on and on to wrap")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("d")
    o.append("")
    o.append("")
    o.append(
        "averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it"
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("e")
    o.append("")
    o.append("")
    o.append("")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("f")
    o.append("")
    o.append("")
    o.append("short")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("g")
    o.append("")
    o.append("")
    o.append("ends with newline\n")
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("h")
    o.append("")
    o.append("")
    o.append(
        "ünïcödé wörds äre böth wïdé and narrow at the same time for byte-length"
        " wrapping"
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("int")
    o.append("i")
    o.append("")
    o.append("5")
    o.append(
        "x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x"
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("string")
    o.append("j")
    o.append("")
    o.append("")
    o.append(
        "word\n   indented continuation that is long enough to need wrapping at narrow"
        " widths"
    )
    o.append("0")
    o.append("")
    o.append("")
    o.append("13")
    o.append("0")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n   "
        "   --bb string        Lorem ipsum dolor sit amet, consectetur adipiscing elit,"
        " sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n         "
        "                Second paragraph line.\n                         \n           "
        '              After blank line. (default "default with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords that go on and on and on and on to"
        " wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it\n      --e string         \n      --f string       "
        "  short\n      --g string         ends with newline\n                        "
        " \n      --h string         ünïcödé wörds äre böth wïdé and narrow at the same"
        " time for byte-length wrapping\n      --i int            x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x x x x x x x x x (default 5)\n     "
        " --j string         word\n                            indented continuation"
        " that is long enough to need wrapping at narrow widths\n"
    )
    o.append("10")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n   "
        "   --bb string        Lorem ipsum dolor sit amet, consectetur adipiscing elit,"
        " sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n         "
        "                Second paragraph line.\n                         \n           "
        '              After blank line. (default "default with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords that go on and on and on and on to"
        " wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it\n      --e string         \n      --f string       "
        "  short\n      --g string         ends with newline\n                        "
        " \n      --h string         ünïcödé wörds äre böth wïdé and narrow at the same"
        " time for byte-length wrapping\n      --i int            x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x x x x x x x x x (default 5)\n     "
        " --j string         word\n                            indented continuation"
        " that is long enough to need wrapping at narrow widths\n"
    )
    o.append("20")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n   "
        "   --bb string        Lorem ipsum dolor sit amet, consectetur adipiscing elit,"
        " sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n         "
        "                Second paragraph line.\n                         \n           "
        '              After blank line. (default "default with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords that go on and on and on and on to"
        " wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it\n      --e string         \n      --f string       "
        "  short\n      --g string         ends with newline\n                        "
        " \n      --h string         ünïcödé wörds äre böth wïdé and narrow at the same"
        " time for byte-length wrapping\n      --i int            x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x x x x x x x x x (default 5)\n     "
        " --j string         word\n                            indented continuation"
        " that is long enough to need wrapping at narrow widths\n"
    )
    o.append("24")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n   "
        "   --bb string        Lorem ipsum dolor sit amet, consectetur adipiscing elit,"
        " sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n         "
        "                Second paragraph line.\n                         \n           "
        '              After blank line. (default "default with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords that go on and on and on and on to"
        " wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it\n      --e string         \n      --f string       "
        "  short\n      --g string         ends with newline\n                        "
        " \n      --h string         ünïcödé wörds äre böth wïdé and narrow at the same"
        " time for byte-length wrapping\n      --i int            x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x x x x x x x x x (default 5)\n     "
        " --j string         word\n                            indented continuation"
        " that is long enough to need wrapping at narrow widths\n"
    )
    o.append("30")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n   "
        "   --bb string        Lorem ipsum dolor sit amet, consectetur adipiscing elit,"
        " sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n         "
        "                Second paragraph line.\n                         \n           "
        '              After blank line. (default "default with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords that go on and on and on and on to"
        " wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it\n      --e string         \n      --f string       "
        "  short\n      --g string         ends with newline\n                        "
        " \n      --h string         ünïcödé wörds äre böth wïdé and narrow at the same"
        " time for byte-length wrapping\n      --i int            x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x x x x x x x x x (default 5)\n     "
        " --j string         word\n                            indented continuation"
        " that is long enough to need wrapping at narrow widths\n"
    )
    o.append("35")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n   "
        "   --bb string        Lorem ipsum dolor sit amet, consectetur adipiscing elit,"
        " sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.\n         "
        "                Second paragraph line.\n                         \n           "
        '              After blank line. (default "default with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords that go on and on and on and on to"
        " wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then short words after it\n      --e string         \n      --f string       "
        "  short\n      --g string         ends with newline\n                        "
        " \n      --h string         ünïcödé wörds äre böth wïdé and narrow at the same"
        " time for byte-length wrapping\n      --i int            x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x x x x x x x x x (default 5)\n     "
        " --j string         word\n                            indented continuation"
        " that is long enough to need wrapping at narrow widths\n"
    )
    o.append("40")
    o.append(
        "  -a, --a string         \n                Lorem ipsum dolor\n               "
        " sit amet,\n                consectetur\n                adipiscing elit,\n   "
        "             sed do eiusmod\n                tempor incididunt\n              "
        "  ut labore et\n                dolore magna aliqua.\n      --bb string       "
        " \n                Lorem ipsum dolor\n                sit amet,\n             "
        "   consectetur\n                adipiscing elit,\n                sed do"
        " eiusmod\n                tempor incididunt\n                ut labore et\n   "
        "             dolore magna\n                aliqua.\n                Second"
        " paragraph\n                line.\n                \n                After"
        ' blank line.\n                (default "default\n                with'
        ' spaces")\n      --c[=true|false]   \n                tab\tseparated\n        '
        "        words that go on\n                and on and on and\n               "
        " on to wrap\n      --d string         \n               "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth\n"
        "                then short words\n                after it\n      --e string  "
        "       \n                \n      --f string         \n                short\n "
        "     --g string         \n                ends with newline\n               "
        " \n      --h string         \n                ünïcödé wörds\n               "
        " äre böth wïdé\n                and narrow at the\n                same time"
        " for\n                byte-length wrapping\n      --i int            \n       "
        "         x x x x x x x x x\n                x x x x x x x x x\n               "
        " x x x x x x x x x\n                x x x x x x x x x\n                x x x"
        " (default 5)\n      --j string         \n                word\n               "
        "    indented\n                continuation that\n                is long"
        " enough to\n                need wrapping at\n                narrow widths\n"
    )
    o.append("45")
    o.append(
        "  -a, --a string         \n                Lorem ipsum dolor sit\n            "
        "    amet, consectetur\n                adipiscing elit, sed do\n              "
        "  eiusmod tempor\n                incididunt ut labore et\n               "
        " dolore magna aliqua.\n      --bb string        \n                Lorem ipsum"
        " dolor sit\n                amet, consectetur\n                adipiscing"
        " elit, sed do\n                eiusmod tempor\n                incididunt ut"
        " labore et\n                dolore magna aliqua.\n                Second"
        " paragraph line.\n                \n                After blank line.\n       "
        '         (default "default with\n                spaces")\n     '
        " --c[=true|false]   \n                tab\tseparated\twords\n               "
        " that go on and on and\n                on and on to wrap\n      --d string   "
        "      \n               "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth\n"
        "                then short words after it\n      --e string         \n        "
        "        \n      --f string         \n                short\n      --g string  "
        "       \n                ends with newline\n                \n      --h string"
        "         \n                ünïcödé wörds äre\n                böth wïdé and"
        " narrow\n                at the same time for\n                byte-length"
        " wrapping\n      --i int            \n                x x x x x x x x x x x"
        " x\n                x x x x x x x x x x x x\n                x x x x x x x x x"
        " x x x\n                x x x (default 5)\n      --j string         \n        "
        "        word\n                   indented\n                continuation that"
        " is\n                long enough to need\n                wrapping at narrow"
        " widths\n"
    )
    o.append("50")
    o.append(
        "  -a, --a string         Lorem ipsum dolor\n                         sit"
        " amet,\n                         consectetur\n                        "
        " adipiscing elit,\n                         sed do eiusmod\n                  "
        "       tempor incididunt\n                         ut labore et dolore\n      "
        "                   magna aliqua.\n      --bb string        Lorem ipsum dolor\n"
        "                         sit amet,\n                         consectetur\n    "
        "                     adipiscing elit,\n                         sed do"
        " eiusmod\n                         tempor incididunt\n                        "
        " ut labore et dolore\n                         magna aliqua.\n                "
        "         Second paragraph\n                         line.\n                   "
        "      \n                         After blank line.\n                        "
        ' (default "default\n                         with spaces")\n     '
        " --c[=true|false]   tab\tseparated\twords\n                         that go on"
        " and on\n                         and on and on to wrap\n      --d string     "
        "    averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth\n"
        "                         then short words\n                         after it\n"
        "      --e string         \n      --f string         short\n      --g string   "
        "      ends with newline\n                         \n      --h string        "
        " ünïcödé wörds\n                         äre böth wïdé\n                      "
        "   and narrow at the\n                         same time for\n                "
        "         byte-length wrapping\n      --i int            x x x x x x x x x x\n "
        "                        x x x x x x x x x x\n                         x x x x"
        " x x x x x x\n                         x x x x x x x x x\n                    "
        "     (default 5)\n      --j string         word\n                           "
        " indented\n                         continuation that\n                       "
        "  is long enough to\n                         need wrapping at\n              "
        "           narrow widths\n"
    )
    o.append("60")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet,\n                        "
        " consectetur adipiscing elit,\n                         sed do eiusmod"
        " tempor\n                         incididunt ut labore et\n                   "
        "      dolore magna aliqua.\n      --bb string        Lorem ipsum dolor sit"
        " amet,\n                         consectetur adipiscing elit,\n               "
        "          sed do eiusmod tempor\n                         incididunt ut labore"
        " et\n                         dolore magna aliqua.\n                        "
        " Second paragraph line.\n                         \n                        "
        ' After blank line. (default\n                         "default with spaces")\n'
        "      --c[=true|false]   tab\tseparated\twords that go\n                      "
        "   on and on and on and on to wrap\n      --d string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth\n"
        "                         then short words after it\n      --e string        "
        " \n      --f string         short\n      --g string         ends with"
        " newline\n                         \n      --h string         ünïcödé wörds"
        " äre böth\n                         wïdé and narrow at the same\n             "
        "            time for byte-length wrapping\n      --i int            x x x x x"
        " x x x x x x x x x x\n                         x x x x x x x x x x x x x x x\n"
        "                         x x x x x x x x x (default 5)\n      --j string      "
        "   word\n                            indented continuation that\n             "
        "            is long enough to need\n                         wrapping at"
        " narrow widths\n"
    )
    o.append("80")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur\n            "
        "             adipiscing elit, sed do eiusmod tempor incididunt\n              "
        "           ut labore et dolore magna aliqua.\n      --bb string        Lorem"
        " ipsum dolor sit amet, consectetur\n                         adipiscing elit,"
        " sed do eiusmod tempor incididunt\n                         ut labore et"
        " dolore magna aliqua.\n                         Second paragraph line.\n      "
        "                   \n                         After blank line. (default"
        ' "default with spaces")\n      --c[=true|false]   tab\tseparated\twords that'
        " go on and on and on and\n                         on to wrap\n      --d"
        " string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth\n"
        "                         then short words after it\n      --e string        "
        " \n      --f string         short\n      --g string         ends with"
        " newline\n                         \n      --h string         ünïcödé wörds"
        " äre böth wïdé and narrow\n                         at the same time for"
        " byte-length wrapping\n      --i int            x x x x x x x x x x x x x x x"
        " x x x x x x x x x x\n                         x x x x x x x x x x x x x x"
        " (default 5)\n      --j string         word\n                           "
        " indented continuation that is long enough to\n                         need"
        " wrapping at narrow widths\n"
    )
    o.append("100")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do\n                         eiusmod tempor incididunt ut labore et"
        " dolore magna aliqua.\n      --bb string        Lorem ipsum dolor sit amet,"
        " consectetur adipiscing elit, sed do\n                         eiusmod tempor"
        " incididunt ut labore et dolore magna aliqua.\n                         Second"
        " paragraph line.\n                         \n                         After"
        ' blank line. (default "default with spaces")\n      --c[=true|false]  '
        " tab\tseparated\twords that go on and on and on and on to wrap\n      --d"
        " string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth\n"
        "                         then short words after it\n      --e string        "
        " \n      --f string         short\n      --g string         ends with"
        " newline\n                         \n      --h string         ünïcödé wörds"
        " äre böth wïdé and narrow at the same time for\n                        "
        " byte-length wrapping\n      --i int            x x x x x x x x x x x x x x x"
        " x x x x x x x x x x x x x x x x x x x x\n                         x x x x"
        " (default 5)\n      --j string         word\n                           "
        " indented continuation that is long enough to need wrapping at\n              "
        "           narrow widths\n"
    )
    o.append("120")
    o.append(
        "  -a, --a string         Lorem ipsum dolor sit amet, consectetur adipiscing"
        " elit, sed do eiusmod tempor incididunt\n                         ut labore et"
        " dolore magna aliqua.\n      --bb string        Lorem ipsum dolor sit amet,"
        " consectetur adipiscing elit, sed do eiusmod tempor incididunt\n              "
        "           ut labore et dolore magna aliqua.\n                         Second"
        " paragraph line.\n                         \n                         After"
        ' blank line. (default "default with spaces")\n      --c[=true|false]  '
        " tab\tseparated\twords that go on and on and on and on to wrap\n      --d"
        " string        "
        " averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth"
        " then\n                         short words after it\n      --e string        "
        " \n      --f string         short\n      --g string         ends with"
        " newline\n                         \n      --h string         ünïcödé wörds"
        " äre böth wïdé and narrow at the same time for byte-length wrapping\n      --i"
        " int            x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x"
        " x x x x x x x x (default 5)\n      --j string         word\n                 "
        "           indented continuation that is long enough to need wrapping at"
        " narrow widths\n"
    )
    return o^
