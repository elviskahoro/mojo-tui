"""GENERATED FILE - do not edit by hand.

Cobra help/usage goldens (tests/goldens/cobra/{usage,help}).
Regenerate with `python3 scripts/gen_w514_cobra_help.py`."""

from std.collections import List


def w514_cases() -> List[String]:
    var o = List[String]()
    o.append("usage")
    o.append("complete")
    o.append("root")
    o.append(
        "Usage:\n  prog [flags]\n  prog [command]\n\nAvailable Commands:\n  d0         "
        " directive 0\n  d1          directive 1\n  d16         directive 16\n  d2     "
        "     directive 2\n  d32         directive 32\n  d4          directive 4\n  d6 "
        "         directive 6\n  d63         directive 63\n  d64         directive 64\n"
        "  d8          directive 8\n  echo        Echo args\n  fgroups     Flag"
        " groups\n  first       First command\n  multi       Shorthand clusters\n "
        " nested      Nested parent\n  noparse     No flag parsing\n  positional  No"
        " subcommands after args\n  second      Second command\n\nFlags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        ' persistent flag\n      --rlocal string        root local\n\nUse "prog'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d0")
    o.append(
        "Usage:\n  prog d0 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d1")
    o.append(
        "Usage:\n  prog d1 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d16")
    o.append(
        "Usage:\n  prog d16 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d2")
    o.append(
        "Usage:\n  prog d2 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d32")
    o.append(
        "Usage:\n  prog d32 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d4")
    o.append(
        "Usage:\n  prog d4 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d6")
    o.append(
        "Usage:\n  prog d6 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d63")
    o.append(
        "Usage:\n  prog d63 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d64")
    o.append(
        "Usage:\n  prog d64 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_d8")
    o.append(
        "Usage:\n  prog d8 [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_deprecated")
    o.append(
        "Usage:\n  prog deprecated [flags]\n\nGlobal Flags:\n      --pbool[=true|false]"
        "   persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_echo")
    o.append(
        "Usage:\n  prog echo [flags]\n\nFlags:\n  -b, --bool[=true|false]   a bool\n "
        " -s, --str string          a string\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_fgroups")
    o.append(
        "Usage:\n  prog fgroups [flags]\n\nFlags:\n      --oa string   oa\n      --ob"
        " string   ob\n      --ra string   ra\n      --rb string   rb\n      --xa"
        " string   xa\n      --xb string   xb\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_first")
    o.append(
        "Usage:\n  prog first [flags]\n\nAliases:\n  first, one\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_hidden")
    o.append(
        "Usage:\n  prog hidden [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_multi")
    o.append(
        "Usage:\n  prog multi [flags]\n\nFlags:\n  -a, --aaa[=true|false]   a\n  -d,"
        " --ddd string         d\n  -s, --sss[=true|false]   s\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_nested")
    o.append(
        "Usage:\n  prog nested [command]\n\nAvailable Commands:\n  leaf1       Leaf"
        " one\n  leaf2       Leaf two\n\nGlobal Flags:\n      --pbool[=true|false]  "
        ' persistent bool\n  -p, --pflag string         persistent flag\n\nUse "prog'
        ' nested [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("complete")
    o.append("root_nested_leaf1")
    o.append(
        "Usage:\n  prog nested leaf1 [flags]\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_nested_leaf2")
    o.append(
        "Usage:\n  prog nested leaf2 [flags]\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_noparse")
    o.append(
        "Usage:\n  prog noparse [flags]\n\nGlobal Flags:\n      --pbool[=true|false]  "
        " persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_positional")
    o.append(
        "Usage:\n  prog positional [flags]\n  prog positional [command]\n\nAvailable"
        " Commands:\n  inner       Inner\n\nFlags:\n      --loc[=true|false]  "
        " local\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n  -p,"
        ' --pflag string         persistent flag\n\nUse "prog positional [command]'
        ' --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("complete")
    o.append("root_positional_inner")
    o.append(
        "Usage:\n  prog positional inner [flags]\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("usage")
    o.append("complete")
    o.append("root_second")
    o.append(
        "Usage:\n  prog second [flags]\n\nFlags:\n      --anyfile string         any"
        " file\n      --count int              how many\n      --dir string            "
        " a directory\n  -f, --file string            input file\n  -l, --level count  "
        "          level\n  -m, --mode string            the mode\n  -o, --opt"
        ' string[="yes"]     optional value\n      --tags strings           tags\n  -v,'
        " --verbose[=true|false]   verbose\n\nGlobal Flags:\n      --pbool[=true|false]"
        "   persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("usage")
    o.append("complete-disabled-cmd")
    o.append("root")
    o.append(
        "Usage:\n  prog\n  prog [command]\n\nAvailable Commands:\n  sub        "
        ' Sub\n\nUse "prog [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("complete-disabled-cmd")
    o.append("root_sub")
    o.append("Usage:\n  prog sub\n")
    o.append("usage")
    o.append("complete-hidden-cmd")
    o.append("root")
    o.append(
        "Usage:\n  prog\n  prog [command]\n\nAvailable Commands:\n  sub        "
        ' Sub\n\nUse "prog [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("complete-hidden-cmd")
    o.append("root_sub")
    o.append("Usage:\n  prog sub\n")
    o.append("usage")
    o.append("complete-options")
    o.append("root")
    o.append(
        "Usage:\n  prog\n  prog [command]\n\nAvailable Commands:\n  fn          Has"
        ' fn\n  own         Own directive\n  sub         Sub cmd\n\nUse "prog [command]'
        ' --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("complete-options")
    o.append("root_fn")
    o.append("Usage:\n  prog fn\n")
    o.append("usage")
    o.append("complete-options")
    o.append("root_own")
    o.append("Usage:\n  prog own\n")
    o.append("usage")
    o.append("complete-options")
    o.append("root_sub")
    o.append("Usage:\n  prog sub\n")
    o.append("usage")
    o.append("complete-user-cmd")
    o.append("root")
    o.append(
        "Usage:\n  prog\n  prog [command]\n\nAvailable Commands:\n  gen         User"
        ' completion\n\nUse "prog [command] --help" for more information about a'
        " command.\n"
    )
    o.append("usage")
    o.append("complete-user-cmd")
    o.append("root_gen")
    o.append("Usage:\n  prog gen\n\nAliases:\n  gen, completion\n")
    o.append("usage")
    o.append("deprecated")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  news       "
        " New sub\n\nFlags:\n      --both[=true|false]   short deprecated\n      --new"
        ' string          new flag\n\nUse "root [command] --help" for more information'
        " about a command.\n"
    )
    o.append("usage")
    o.append("deprecated")
    o.append("root_news")
    o.append("Usage:\n  root news\n")
    o.append("usage")
    o.append("deprecated")
    o.append("root_olds")
    o.append("Usage:\n  root olds\n")
    o.append("usage")
    o.append("empty-use")
    o.append("root")
    o.append(
        'Usage:\n  \n   [command]\n\nAvailable Commands:\n  sub         Sub\n\nUse "'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("empty-use")
    o.append("root_sub")
    o.append("Usage:\n   sub\n")
    o.append("usage")
    o.append("groups")
    o.append("root")
    o.append(
        "Usage:\n  root\n  root [command]\n\nCore Commands:\n  start       Start it\n "
        " stop        Stop it\n\nExtra Commands:\n  plug        Plug it\n\nHelp"
        ' Commands:\n\nAdditional Commands:\n  loose       No group\n\nUse "root'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("groups")
    o.append("root_hidden")
    o.append("Usage:\n  root hidden\n")
    o.append("usage")
    o.append("groups")
    o.append("root_loose")
    o.append("Usage:\n  root loose\n")
    o.append("usage")
    o.append("groups")
    o.append("root_plug")
    o.append("Usage:\n  root plug\n")
    o.append("usage")
    o.append("groups")
    o.append("root_start")
    o.append("Usage:\n  root start\n")
    o.append("usage")
    o.append("groups")
    o.append("root_stop")
    o.append("Usage:\n  root stop\n")
    o.append("usage")
    o.append("groups-all-grouped")
    o.append("root")
    o.append(
        'Usage:\n  root\n  root [command]\n\nGroup 1:\n  a           A\n\nUse "root'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("groups-all-grouped")
    o.append("root_a")
    o.append("Usage:\n  root a\n")
    o.append("usage")
    o.append("groups-ungrouped-help")
    o.append("root")
    o.append(
        'Usage:\n  root\n  root [command]\n\nGroup 1:\n  a           A\n\nUse "root'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("groups-ungrouped-help")
    o.append("root_a")
    o.append("Usage:\n  root a\n")
    o.append("usage")
    o.append("help-topics")
    o.append("root")
    o.append(
        "Usage:\n  root [command]\n\nAvailable Commands:\n  cmd         Runnable\n "
        " group       Non-runnable parent\n\nAdditional help topics:\n  root topic  A"
        ' help topic\n\nUse "root [command] --help" for more information about a'
        " command.\n"
    )
    o.append("usage")
    o.append("help-topics")
    o.append("root_cmd")
    o.append("Usage:\n  root cmd\n")
    o.append("usage")
    o.append("help-topics")
    o.append("root_group")
    o.append(
        "Usage:\n  root group [command]\n\nAvailable Commands:\n  leaf       "
        ' Leaf\n\nUse "root group [command] --help" for more information about a'
        " command.\n"
    )
    o.append("usage")
    o.append("help-topics")
    o.append("root_group_leaf")
    o.append("Usage:\n  root group leaf\n")
    o.append("usage")
    o.append("help-topics")
    o.append("root_topic")
    o.append("Usage:\n")
    o.append("usage")
    o.append("minimal")
    o.append("root")
    o.append("Usage:\n  min\n")
    o.append("usage")
    o.append("nested")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  other      "
        " Other command\n  parent      Parent command\n\nFlags:\n     "
        " --bar[=true|false]       parent bar usage\n  -c, --config file           "
        " config file\n  -l, --local string           root-only local flag\n  -v,"
        ' --verbose[=true|false]   verbose output\n\nUse "root [command] --help" for'
        " more information about a command.\n"
    )
    o.append("usage")
    o.append("nested")
    o.append("root_other")
    o.append(
        "Usage:\n  root other [flags]\n\nAliases:\n  other, oth, o\n\nGlobal Flags:\n  "
        "    --bar[=true|false]       parent bar usage\n  -c, --config file           "
        " config file\n  -v, --verbose[=true|false]   verbose output\n"
    )
    o.append("usage")
    o.append("nested")
    o.append("root_parent")
    o.append(
        "Usage:\n  root parent [flags]\n  root parent [command]\n\nAvailable"
        " Commands:\n  child       Child command\n\nFlags:\n      --foo[=true|false]  "
        " parent foo usage\n  -p, --pflag int          parent persistent (default"
        " 1)\n\nGlobal Flags:\n      --bar[=true|false]       parent bar usage\n  -c,"
        " --config file            config file\n  -v, --verbose[=true|false]   verbose"
        ' output\n\nUse "root parent [command] --help" for more information about a'
        " command.\n"
    )
    o.append("usage")
    o.append("nested")
    o.append("root_parent_child")
    o.append(
        "Usage:\n  root parent child [file] [flags]\n\nFlags:\n      --baz[=true|false]"
        "   child baz usage\n      --config string      shadows root config (default"
        ' "child.yaml")\n      --foo[=true|false]   child foo usage\n\nGlobal Flags:\n '
        "     --bar[=true|false]       parent bar usage\n  -p, --pflag int             "
        " parent persistent (default 1)\n  -v, --verbose[=true|false]   verbose"
        " output\n"
    )
    o.append("usage")
    o.append("plugin")
    o.append("root")
    o.append(
        "Usage:\n  kubectl plugin\n  kubectl plugin [command]\n\nAvailable Commands:\n "
        ' sub         Sub command\n\nUse "kubectl plugin [command] --help" for more'
        " information about a command.\n"
    )
    o.append("usage")
    o.append("plugin")
    o.append("root_sub")
    o.append("Usage:\n  kubectl plugin sub [arg]\n")
    o.append("usage")
    o.append("plugin-empty-display")
    o.append("root")
    o.append("Usage:\n  \n")
    o.append("usage")
    o.append("required")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  child      "
        " \n  raw         \n\nFlags:\n      --bar1 string   \n      --bar2 string   \n "
        '     --foo1 string   \n      --foo2 string\n\nUse "root [command] --help" for'
        " more information about a command.\n"
    )
    o.append("usage")
    o.append("required")
    o.append("root_child")
    o.append(
        "Usage:\n  root child [flags]\n\nGlobal Flags:\n      --foo1 string   \n     "
        " --foo2 string\n"
    )
    o.append("usage")
    o.append("required")
    o.append("root_raw")
    o.append(
        "Usage:\n  root raw [flags]\n\nGlobal Flags:\n      --foo1 string   \n     "
        " --foo2 string\n"
    )
    o.append("usage")
    o.append("simple")
    o.append("root")
    o.append(
        "Usage:\n  simple [flags]\n\nExamples:\n  simple --string1 x\n  simple"
        " -b=false\n\nFlags:\n      --arr stringArray          a string array flag\n   "
        "   --bool1[=true|false]       a bool flag\n      --bool2[=true|false]       a"
        " bool flag (default true)\n  -b, --bool3[=true|false]       a bool flag"
        ' (default true)\n      --color color[="always"]   when to use color (default'
        ' "auto")\n  -d, --dur duration             a duration flag (default 1m30s)\n  '
        "    --float1 float             a float flag\n  -f, --float3 float            "
        " a float flag (default 10)\n      --int1 int                 an int flag\n    "
        "  --int2 int                 an int flag (default 10)\n  -i, --int3 int       "
        "          an int flag (default 10)\n      --ints ints                an int"
        " slice flag (default [1,2])\n      --labels stringToString    a map flag"
        " (default [])\n      --string1 string           a string flag (default"
        ' "default-value")\n      --string2 string           a string flag\n  -s,'
        " --string3 string           a string flag\n  -t, --tags strings             a"
        " string slice flag (default [a,b])\n  -v, --verbose count            a count"
        " flag\n"
    )
    o.append("usage")
    o.append("simple")
    o.append("root_man")
    o.append("Usage:\n  simple man\n")
    o.append("usage")
    o.append("sorting")
    o.append("root")
    o.append(
        "Usage:\n  root\n  root [command]\n\nAvailable Commands:\n  Zeta        Z\n "
        ' alpha       a\n  beta        b\n  middle      m\n\nUse "root [command]'
        ' --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("sorting")
    o.append("root_Zeta")
    o.append("Usage:\n  root Zeta\n")
    o.append("usage")
    o.append("sorting")
    o.append("root_alpha")
    o.append("Usage:\n  root alpha\n")
    o.append("usage")
    o.append("sorting")
    o.append("root_beta")
    o.append("Usage:\n  root beta\n")
    o.append("usage")
    o.append("sorting")
    o.append("root_middle")
    o.append("Usage:\n  root middle\n")
    o.append("usage")
    o.append("sorting-disabled")
    o.append("root")
    o.append(
        "Usage:\n  root\n  root [command]\n\nAvailable Commands:\n  middle      m\n "
        ' Zeta        Z\n  alpha       a\n  beta        b\n\nUse "root [command]'
        ' --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("sorting-disabled")
    o.append("root_Zeta")
    o.append("Usage:\n  root Zeta\n")
    o.append("usage")
    o.append("sorting-disabled")
    o.append("root_alpha")
    o.append("Usage:\n  root alpha\n")
    o.append("usage")
    o.append("sorting-disabled")
    o.append("root_beta")
    o.append("Usage:\n  root beta\n")
    o.append("usage")
    o.append("sorting-disabled")
    o.append("root_middle")
    o.append("Usage:\n  root middle\n")
    o.append("usage")
    o.append("unicode")
    o.append("root")
    o.append(
        "Usage:\n  héllo\n  héllo [command]\n\nAvailable Commands:\n  ab         "
        " ascii\n  ñandú       bird\n  日本          日本語の説明\n\nAdditional help topics:\n "
        ' héllo über     topic\n\nUse "héllo [command] --help" for more information'
        " about a command.\n"
    )
    o.append("usage")
    o.append("unicode")
    o.append("root_ab")
    o.append("Usage:\n  héllo ab\n")
    o.append("usage")
    o.append("unicode")
    o.append("root_x65e5x672c")
    o.append("Usage:\n  héllo 日本\n")
    o.append("usage")
    o.append("unicode")
    o.append("root_xf1andxfa")
    o.append("Usage:\n  héllo ñandú\n")
    o.append("usage")
    o.append("unicode")
    o.append("root_xfcber")
    o.append("Usage:\n")
    o.append("usage")
    o.append("valid-args")
    o.append("root")
    o.append("Usage:\n  root\n")
    o.append("usage")
    o.append("validators")
    o.append("root")
    o.append(
        "Usage:\n  root\n  root [command]\n\nAvailable Commands:\n  arbitrary       \n "
        " exact1          \n  exact2          \n  exactvalid      \n  legacy         "
        " \n  legacy-parent   \n  matchall        \n  max2            \n  min1         "
        "   \n  min2            \n  noargs          \n  noargs-valid    \n  nodup      "
        '     \n  onlyvalid       \n  onlyvalid-empty \n  range           \n\nUse "root'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("usage")
    o.append("validators")
    o.append("root_arbitrary")
    o.append("Usage:\n  root arbitrary\n")
    o.append("usage")
    o.append("validators")
    o.append("root_exact1")
    o.append("Usage:\n  root exact1\n")
    o.append("usage")
    o.append("validators")
    o.append("root_exact2")
    o.append("Usage:\n  root exact2\n")
    o.append("usage")
    o.append("validators")
    o.append("root_exactvalid")
    o.append("Usage:\n  root exactvalid\n")
    o.append("usage")
    o.append("validators")
    o.append("root_legacy-parent")
    o.append(
        "Usage:\n  root legacy-parent\n  root legacy-parent [command]\n\nAvailable"
        ' Commands:\n  kid         \n\nUse "root legacy-parent [command] --help" for'
        " more information about a command.\n"
    )
    o.append("usage")
    o.append("validators")
    o.append("root_legacy-parent_kid")
    o.append("Usage:\n  root legacy-parent kid\n")
    o.append("usage")
    o.append("validators")
    o.append("root_legacy")
    o.append("Usage:\n  root legacy\n")
    o.append("usage")
    o.append("validators")
    o.append("root_matchall")
    o.append("Usage:\n  root matchall\n")
    o.append("usage")
    o.append("validators")
    o.append("root_max2")
    o.append("Usage:\n  root max2\n")
    o.append("usage")
    o.append("validators")
    o.append("root_min1")
    o.append("Usage:\n  root min1\n")
    o.append("usage")
    o.append("validators")
    o.append("root_min2")
    o.append("Usage:\n  root min2\n")
    o.append("usage")
    o.append("validators")
    o.append("root_noargs-valid")
    o.append("Usage:\n  root noargs-valid\n")
    o.append("usage")
    o.append("validators")
    o.append("root_noargs")
    o.append("Usage:\n  root noargs\n")
    o.append("usage")
    o.append("validators")
    o.append("root_nodup")
    o.append("Usage:\n  root nodup\n")
    o.append("usage")
    o.append("validators")
    o.append("root_onlyvalid-empty")
    o.append("Usage:\n  root onlyvalid-empty\n")
    o.append("usage")
    o.append("validators")
    o.append("root_onlyvalid")
    o.append("Usage:\n  root onlyvalid\n")
    o.append("usage")
    o.append("validators")
    o.append("root_range")
    o.append("Usage:\n  root range\n")
    o.append("usage")
    o.append("version")
    o.append("root")
    o.append(
        "Usage:\n  root\n  root [command]\n\nAvailable Commands:\n  sub         \n "
        ' vsub        \n\nUse "root [command] --help" for more information about a'
        " command.\n"
    )
    o.append("usage")
    o.append("version")
    o.append("root_sub")
    o.append("Usage:\n  root sub\n")
    o.append("usage")
    o.append("version")
    o.append("root_vsub")
    o.append("Usage:\n  root vsub\n")
    o.append("usage")
    o.append("version-empty-name")
    o.append("root")
    o.append("Usage:\n  \n")
    o.append("usage")
    o.append("version-short-taken")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n\nFlags:\n  -v, --verbose[=true|false]   verbose\n"
    )
    o.append("usage")
    o.append("version-user-flag")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n\nFlags:\n      --version[=true|false]   user version"
        " flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root")
    o.append(
        "Program\n\nUsage:\n  prog [flags]\n  prog [command]\n\nAvailable Commands:\n "
        " completion  Generate the autocompletion script for the specified shell\n  d0 "
        "         directive 0\n  d1          directive 1\n  d16         directive 16\n "
        " d2          directive 2\n  d32         directive 32\n  d4          directive"
        " 4\n  d6          directive 6\n  d63         directive 63\n  d64        "
        " directive 64\n  d8          directive 8\n  echo        Echo args\n  fgroups  "
        "   Flag groups\n  first       First command\n  help        Help about any"
        " command\n  multi       Shorthand clusters\n  nested      Nested parent\n "
        " noparse     No flag parsing\n  positional  No subcommands after args\n "
        " second      Second command\n\nFlags:\n  -h, --help[=true|false]    help for"
        " prog\n      --pbool[=true|false]   persistent bool\n  -p, --pflag string     "
        '    persistent flag\n      --rlocal string        root local\n\nUse "prog'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("complete")
    o.append("root_d0")
    o.append(
        "directive 0\n\nUsage:\n  prog d0 [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for d0\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n"
        "  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d1")
    o.append(
        "directive 1\n\nUsage:\n  prog d1 [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for d1\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n"
        "  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d16")
    o.append(
        "directive 16\n\nUsage:\n  prog d16 [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for d16\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d2")
    o.append(
        "directive 2\n\nUsage:\n  prog d2 [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for d2\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n"
        "  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d32")
    o.append(
        "directive 32\n\nUsage:\n  prog d32 [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for d32\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d4")
    o.append(
        "directive 4\n\nUsage:\n  prog d4 [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for d4\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n"
        "  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d6")
    o.append(
        "directive 6\n\nUsage:\n  prog d6 [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for d6\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n"
        "  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d63")
    o.append(
        "directive 63\n\nUsage:\n  prog d63 [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for d63\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d64")
    o.append(
        "directive 64\n\nUsage:\n  prog d64 [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for d64\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_d8")
    o.append(
        "directive 8\n\nUsage:\n  prog d8 [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for d8\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n"
        "  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_deprecated")
    o.append(
        'Command "deprecated" is deprecated, no\nDeprecated\n\nUsage:\n  prog'
        " deprecated [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " deprecated\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n "
        " -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_echo")
    o.append(
        "Echo args\n\nUsage:\n  prog echo [flags]\n\nFlags:\n  -b, --bool[=true|false] "
        "  a bool\n  -h, --help[=true|false]   help for echo\n  -s, --str string       "
        "   a string\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n "
        " -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_fgroups")
    o.append(
        "Flag groups\n\nUsage:\n  prog fgroups [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for fgroups\n      --oa string           oa\n     "
        " --ob string           ob\n      --ra string           ra\n      --rb string  "
        "         rb\n      --xa string           xa\n      --xb string          "
        " xb\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n  -p,"
        " --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_first")
    o.append(
        "First command\n\nUsage:\n  prog first [flags]\n\nAliases:\n  first,"
        " one\n\nFlags:\n  -h, --help[=true|false]   help for first\n\nGlobal Flags:\n "
        "     --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_hidden")
    o.append(
        "Hidden\n\nUsage:\n  prog hidden [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for hidden\n\nGlobal Flags:\n      --pbool[=true|false]   persistent"
        " bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_multi")
    o.append(
        "Shorthand clusters\n\nUsage:\n  prog multi [flags]\n\nFlags:\n  -a,"
        " --aaa[=true|false]    a\n  -d, --ddd string          d\n  -h,"
        " --help[=true|false]   help for multi\n  -s, --sss[=true|false]    s\n\nGlobal"
        " Flags:\n      --pbool[=true|false]   persistent bool\n  -p, --pflag string   "
        "      persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_nested")
    o.append(
        "Nested parent\n\nUsage:\n  prog nested [command]\n\nAvailable Commands:\n "
        " leaf1       Leaf one\n  leaf2       Leaf two\n\nFlags:\n  -h,"
        " --help[=true|false]   help for nested\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        ' persistent flag\n\nUse "prog nested [command] --help" for more information'
        " about a command.\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_nested_leaf1")
    o.append(
        "Leaf one\n\nUsage:\n  prog nested leaf1 [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for leaf1\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_nested_leaf2")
    o.append(
        "Leaf two\n\nUsage:\n  prog nested leaf2 [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for leaf2\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_noparse")
    o.append('run: prog noparse args=["--help"]\n')
    o.append("help")
    o.append("complete")
    o.append("root_positional")
    o.append(
        "No subcommands after args\n\nUsage:\n  prog positional [flags]\n  prog"
        " positional [command]\n\nAvailable Commands:\n  inner       Inner\n\nFlags:\n "
        " -h, --help[=true|false]   help for positional\n      --loc[=true|false]   "
        " local\n\nGlobal Flags:\n      --pbool[=true|false]   persistent bool\n  -p,"
        ' --pflag string         persistent flag\n\nUse "prog positional [command]'
        ' --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("complete")
    o.append("root_positional_inner")
    o.append(
        "Inner\n\nUsage:\n  prog positional inner [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for inner\n\nGlobal Flags:\n     "
        " --pbool[=true|false]   persistent bool\n  -p, --pflag string        "
        " persistent flag\n"
    )
    o.append("help")
    o.append("complete")
    o.append("root_second")
    o.append(
        "Second command\n\nUsage:\n  prog second [flags]\n\nFlags:\n      --anyfile"
        " string         any file\n      --count int              how many\n      --dir"
        " string             a directory\n  -f, --file string            input file\n "
        " -h, --help[=true|false]      help for second\n  -l, --level count           "
        ' level\n  -m, --mode string            the mode\n  -o, --opt string[="yes"]   '
        "  optional value\n      --tags strings           tags\n  -v,"
        " --verbose[=true|false]   verbose\n\nGlobal Flags:\n      --pbool[=true|false]"
        "   persistent bool\n  -p, --pflag string         persistent flag\n"
    )
    o.append("help")
    o.append("complete-disabled-cmd")
    o.append("root")
    o.append(
        "Usage:\n  prog [flags]\n  prog [command]\n\nAvailable Commands:\n  help       "
        " Help about any command\n  sub         Sub\n\nFlags:\n  -h,"
        ' --help[=true|false]   help for prog\n\nUse "prog [command] --help" for more'
        " information about a command.\n"
    )
    o.append("help")
    o.append("complete-disabled-cmd")
    o.append("root_sub")
    o.append(
        "Sub\n\nUsage:\n  prog sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for sub\n"
    )
    o.append("help")
    o.append("complete-hidden-cmd")
    o.append("root")
    o.append(
        "Usage:\n  prog [flags]\n  prog [command]\n\nAvailable Commands:\n  help       "
        " Help about any command\n  sub         Sub\n\nFlags:\n  -h,"
        ' --help[=true|false]   help for prog\n\nUse "prog [command] --help" for more'
        " information about a command.\n"
    )
    o.append("help")
    o.append("complete-hidden-cmd")
    o.append("root_sub")
    o.append(
        "Sub\n\nUsage:\n  prog sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for sub\n"
    )
    o.append("help")
    o.append("complete-options")
    o.append("root")
    o.append(
        "Usage:\n  prog [flags]\n  prog [command]\n\nAvailable Commands:\n  completion "
        " Generate the autocompletion script for the specified shell\n  fn          Has"
        " fn\n  help        Help about any command\n  own         Own directive\n  sub "
        "        Sub cmd\n\nFlags:\n  -h, --help[=true|false]   help for prog\n\nUse"
        ' "prog [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("complete-options")
    o.append("root_fn")
    o.append(
        "Has fn\n\nUsage:\n  prog fn [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for fn\n"
    )
    o.append("help")
    o.append("complete-options")
    o.append("root_own")
    o.append(
        "Own directive\n\nUsage:\n  prog own [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for own\n"
    )
    o.append("help")
    o.append("complete-options")
    o.append("root_sub")
    o.append(
        "Sub cmd\n\nUsage:\n  prog sub [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for sub\n"
    )
    o.append("help")
    o.append("complete-user-cmd")
    o.append("root")
    o.append(
        "Usage:\n  prog [flags]\n  prog [command]\n\nAvailable Commands:\n  gen        "
        " User completion\n  help        Help about any command\n\nFlags:\n  -h,"
        ' --help[=true|false]   help for prog\n\nUse "prog [command] --help" for more'
        " information about a command.\n"
    )
    o.append("help")
    o.append("complete-user-cmd")
    o.append("root_gen")
    o.append(
        "User completion\n\nUsage:\n  prog gen [flags]\n\nAliases:\n  gen,"
        " completion\n\nFlags:\n  -h, --help[=true|false]   help for gen\n"
    )
    o.append("help")
    o.append("deprecated")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  completion "
        " Generate the autocompletion script for the specified shell\n  help       "
        " Help about any command\n  news        New sub\n\nFlags:\n     "
        " --both[=true|false]   short deprecated\n  -h, --help[=true|false]   help for"
        ' root\n      --new string          new flag\n\nUse "root [command] --help" for'
        " more information about a command.\n"
    )
    o.append("help")
    o.append("deprecated")
    o.append("root_news")
    o.append(
        "New sub\n\nUsage:\n  root news [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for news\n"
    )
    o.append("help")
    o.append("deprecated")
    o.append("root_olds")
    o.append(
        'Command "olds" is deprecated, use news instead\nOld sub\n\nUsage:\n  root olds'
        " [flags]\n\nFlags:\n  -h, --help[=true|false]   help for olds\n"
    )
    o.append("help")
    o.append("empty-use")
    o.append("root")
    o.append(
        "Usage:\n   [flags]\n   [command]\n\nAvailable Commands:\n  completion "
        " Generate the autocompletion script for the specified shell\n  help       "
        " Help about any command\n  sub         Sub\n\nFlags:\n  -h,"
        ' --help[=true|false]   help for this command\n\nUse " [command] --help" for'
        " more information about a command.\n"
    )
    o.append("help")
    o.append("empty-use")
    o.append("root_sub")
    o.append(
        "Sub\n\nUsage:\n   sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " sub\n"
    )
    o.append("help")
    o.append("groups")
    o.append("root")
    o.append(
        "Root\n\nUsage:\n  root [flags]\n  root [command]\n\nCore Commands:\n  start   "
        "    Start it\n  stop        Stop it\n\nExtra Commands:\n  plug        Plug"
        " it\n\nHelp Commands:\n  completion  Generate the autocompletion script for"
        " the specified shell\n  help        Help about any command\n\nAdditional"
        " Commands:\n  loose       No group\n\nFlags:\n  -h, --help[=true|false]   help"
        ' for root\n\nUse "root [command] --help" for more information about a'
        " command.\n"
    )
    o.append("help")
    o.append("groups")
    o.append("root_hidden")
    o.append(
        "Usage:\n  root hidden [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " hidden\n"
    )
    o.append("help")
    o.append("groups")
    o.append("root_loose")
    o.append(
        "No group\n\nUsage:\n  root loose [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for loose\n"
    )
    o.append("help")
    o.append("groups")
    o.append("root_plug")
    o.append(
        "Plug it\n\nUsage:\n  root plug [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for plug\n"
    )
    o.append("help")
    o.append("groups")
    o.append("root_start")
    o.append(
        "Start it\n\nUsage:\n  root start [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for start\n"
    )
    o.append("help")
    o.append("groups")
    o.append("root_stop")
    o.append(
        "Stop it\n\nUsage:\n  root stop [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for stop\n"
    )
    o.append("help")
    o.append("groups-all-grouped")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nGroup 1:\n  a           A\n "
        " completion  Generate the autocompletion script for the specified shell\n "
        " help        Help about any command\n\nFlags:\n  -h, --help[=true|false]  "
        ' help for root\n\nUse "root [command] --help" for more information about a'
        " command.\n"
    )
    o.append("help")
    o.append("groups-all-grouped")
    o.append("root_a")
    o.append(
        "A\n\nUsage:\n  root a [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for a\n"
    )
    o.append("help")
    o.append("groups-ungrouped-help")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nGroup 1:\n  a          "
        " A\n\nAdditional Commands:\n  completion  Generate the autocompletion script"
        " for the specified shell\n  help        Help about any command\n\nFlags:\n "
        ' -h, --help[=true|false]   help for root\n\nUse "root [command] --help" for'
        " more information about a command.\n"
    )
    o.append("help")
    o.append("groups-ungrouped-help")
    o.append("root_a")
    o.append(
        "A\n\nUsage:\n  root a [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for a\n"
    )
    o.append("help")
    o.append("help-topics")
    o.append("root")
    o.append(
        "Root\n\nUsage:\n  root [command]\n\nAvailable Commands:\n  cmd        "
        " Runnable\n  completion  Generate the autocompletion script for the specified"
        " shell\n  group       Non-runnable parent\n  help        Help about any"
        " command\n\nFlags:\n  -h, --help[=true|false]   help for root\n\nAdditional"
        ' help topics:\n  root topic      A help topic\n\nUse "root [command] --help"'
        " for more information about a command.\n"
    )
    o.append("help")
    o.append("help-topics")
    o.append("root_cmd")
    o.append(
        "Runnable\n\nUsage:\n  root cmd [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for cmd\n"
    )
    o.append("help")
    o.append("help-topics")
    o.append("root_group")
    o.append(
        "Non-runnable parent\n\nUsage:\n  root group [command]\n\nAvailable Commands:\n"
        "  leaf        Leaf\n\nFlags:\n  -h, --help[=true|false]   help for"
        ' group\n\nUse "root group [command] --help" for more information about a'
        " command.\n"
    )
    o.append("help")
    o.append("help-topics")
    o.append("root_group_leaf")
    o.append(
        "Leaf\n\nUsage:\n  root group leaf [flags]\n\nFlags:\n  -h, --help[=true|false]"
        "   help for leaf\n"
    )
    o.append("help")
    o.append("help-topics")
    o.append("root_topic")
    o.append("Topic long text.\n\n")
    o.append("help")
    o.append("minimal")
    o.append("root")
    o.append(
        "Usage:\n  min [flags]\n\nFlags:\n  -h, --help[=true|false]   help for min\n"
    )
    o.append("help")
    o.append("nested")
    o.append("root")
    o.append(
        "Root command\n\nUsage:\n  root [flags]\n  root [command]\n\nAvailable"
        " Commands:\n  completion  Generate the autocompletion script for the specified"
        " shell\n  help        Help about any command\n  other       Other command\n "
        " parent      Parent command\n\nFlags:\n      --bar[=true|false]       parent"
        " bar usage\n  -c, --config file            config file\n  -h,"
        " --help[=true|false]      help for root\n  -l, --local string          "
        " root-only local flag\n  -v, --verbose[=true|false]   verbose output\n\nUse"
        ' "root [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("nested")
    o.append("root_other")
    o.append(
        "Other command\n\nUsage:\n  root other [flags]\n\nAliases:\n  other, oth,"
        " o\n\nFlags:\n  -h, --help[=true|false]   help for other\n\nGlobal Flags:\n   "
        "   --bar[=true|false]       parent bar usage\n  -c, --config file           "
        " config file\n  -v, --verbose[=true|false]   verbose output\n"
    )
    o.append("help")
    o.append("nested")
    o.append("root_parent")
    o.append(
        "Parent command\n\nUsage:\n  root parent [flags]\n  root parent"
        " [command]\n\nAvailable Commands:\n  child       Child command\n\nFlags:\n    "
        "  --foo[=true|false]    parent foo usage\n  -h, --help[=true|false]   help for"
        " parent\n  -p, --pflag int           parent persistent (default 1)\n\nGlobal"
        " Flags:\n      --bar[=true|false]       parent bar usage\n  -c, --config file "
        "           config file\n  -v, --verbose[=true|false]   verbose output\n\nUse"
        ' "root parent [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("nested")
    o.append("root_parent_child")
    o.append(
        "Child command\n\nUsage:\n  root parent child [file] [flags]\n\nFlags:\n     "
        " --baz[=true|false]    child baz usage\n      --config string       shadows"
        ' root config (default "child.yaml")\n      --foo[=true|false]    child foo'
        " usage\n  -h, --help[=true|false]   help for child\n\nGlobal Flags:\n     "
        " --bar[=true|false]       parent bar usage\n  -p, --pflag int             "
        " parent persistent (default 1)\n  -v, --verbose[=true|false]   verbose"
        " output\n"
    )
    o.append("help")
    o.append("plugin")
    o.append("root")
    o.append(
        "Usage:\n  kubectl plugin [flags]\n  kubectl plugin [command]\n\nAvailable"
        " Commands:\n  completion  Generate the autocompletion script for the specified"
        " shell\n  help        Help about any command\n  sub         Sub"
        " command\n\nFlags:\n  -h, --help[=true|false]      help for kubectl plugin\n "
        ' -v, --version[=true|false]   version for kubectl plugin\n\nUse "kubectl'
        ' plugin [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("plugin")
    o.append("root_sub")
    o.append(
        "Sub command\n\nUsage:\n  kubectl plugin sub [arg] [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for sub\n"
    )
    o.append("help")
    o.append("plugin-empty-display")
    o.append("root")
    o.append(
        "Usage:\n   [flags]\n\nFlags:\n  -h, --help[=true|false]      help for this"
        " command\n  -v, --version[=true|false]   version for\n"
    )
    o.append("help")
    o.append("required")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  child      "
        " \n  completion  Generate the autocompletion script for the specified shell\n "
        " help        Help about any command\n  raw         \n\nFlags:\n      --bar1"
        " string         \n      --bar2 string         \n      --foo1 string         \n"
        "      --foo2 string         \n  -h, --help[=true|false]   help for root\n\nUse"
        ' "root [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("required")
    o.append("root_child")
    o.append(
        "Usage:\n  root child [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " child\n\nGlobal Flags:\n      --foo1 string   \n      --foo2 string\n"
    )
    o.append("help")
    o.append("required")
    o.append("root_raw")
    o.append('run: root raw args=["--help"]\n')
    o.append("help")
    o.append("simple")
    o.append("root")
    o.append(
        "A simple command.\n\nIt has a long description.\n\nUsage:\n  simple [flags]\n "
        " simple [command]\n\nExamples:\n  simple --string1 x\n  simple"
        " -b=false\n\nAvailable Commands:\n  completion  Generate the autocompletion"
        " script for the specified shell\n  help        Help about any"
        " command\n\nFlags:\n      --arr stringArray          a string array flag\n    "
        "  --bool1[=true|false]       a bool flag\n      --bool2[=true|false]       a"
        " bool flag (default true)\n  -b, --bool3[=true|false]       a bool flag"
        ' (default true)\n      --color color[="always"]   when to use color (default'
        ' "auto")\n  -d, --dur duration             a duration flag (default 1m30s)\n  '
        "    --float1 float             a float flag\n  -f, --float3 float            "
        " a float flag (default 10)\n  -h, --help[=true|false]        help for simple\n"
        "      --int1 int                 an int flag\n      --int2 int                "
        " an int flag (default 10)\n  -i, --int3 int                 an int flag"
        " (default 10)\n      --ints ints                an int slice flag (default"
        " [1,2])\n      --labels stringToString    a map flag (default [])\n     "
        ' --string1 string           a string flag (default "default-value")\n     '
        " --string2 string           a string flag\n  -s, --string3 string           a"
        " string flag\n  -t, --tags strings             a string slice flag (default"
        ' [a,b])\n  -v, --verbose count            a count flag\n\nUse "simple'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("simple")
    o.append("root_man")
    o.append(
        "Generates manpages\n\nUsage:\n  simple man [flags]\n\nFlags:\n  -h,"
        " --help[=true|false]   help for man\n"
    )
    o.append("help")
    o.append("sorting")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  Zeta       "
        " Z\n  alpha       a\n  beta        b\n  completion  Generate the"
        " autocompletion script for the specified shell\n  help        Help about any"
        " command\n  middle      m\n\nFlags:\n  -h, --help[=true|false]   help for"
        ' root\n\nUse "root [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("sorting")
    o.append("root_Zeta")
    o.append(
        "Z\n\nUsage:\n  root Zeta [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for Zeta\n"
    )
    o.append("help")
    o.append("sorting")
    o.append("root_alpha")
    o.append(
        "a\n\nUsage:\n  root alpha [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for alpha\n"
    )
    o.append("help")
    o.append("sorting")
    o.append("root_beta")
    o.append(
        "b\n\nUsage:\n  root beta [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for beta\n"
    )
    o.append("help")
    o.append("sorting")
    o.append("root_middle")
    o.append(
        "m\n\nUsage:\n  root middle [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for middle\n"
    )
    o.append("help")
    o.append("sorting-disabled")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  middle     "
        " m\n  Zeta        Z\n  alpha       a\n  beta        b\n  help        Help"
        " about any command\n  completion  Generate the autocompletion script for the"
        " specified shell\n\nFlags:\n  -h, --help[=true|false]   help for root\n\nUse"
        ' "root [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("sorting-disabled")
    o.append("root_Zeta")
    o.append(
        "Z\n\nUsage:\n  root Zeta [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for Zeta\n"
    )
    o.append("help")
    o.append("sorting-disabled")
    o.append("root_alpha")
    o.append(
        "a\n\nUsage:\n  root alpha [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for alpha\n"
    )
    o.append("help")
    o.append("sorting-disabled")
    o.append("root_beta")
    o.append(
        "b\n\nUsage:\n  root beta [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for beta\n"
    )
    o.append("help")
    o.append("sorting-disabled")
    o.append("root_middle")
    o.append(
        "m\n\nUsage:\n  root middle [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for middle\n"
    )
    o.append("help")
    o.append("unicode")
    o.append("root")
    o.append(
        "Greeter\n\nUsage:\n  héllo [flags]\n  héllo [command]\n\nAvailable Commands:\n"
        "  ab          ascii\n  completion  Generate the autocompletion script for the"
        " specified shell\n  help        Help about any command\n  ñandú       bird\n "
        " 日本          日本語の説明\n\nFlags:\n  -h, --help[=true|false]   help for"
        ' héllo\n\nAdditional help topics:\n  héllo über        topic\n\nUse "héllo'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("unicode")
    o.append("root_ab")
    o.append(
        "ascii\n\nUsage:\n  héllo ab [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for ab\n"
    )
    o.append("help")
    o.append("unicode")
    o.append("root_x65e5x672c")
    o.append(
        "日本語の説明\n\nUsage:\n  héllo 日本 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for 日本\n"
    )
    o.append("help")
    o.append("unicode")
    o.append("root_xf1andxfa")
    o.append(
        "bird\n\nUsage:\n  héllo ñandú [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for ñandú\n"
    )
    o.append("help")
    o.append("unicode")
    o.append("root_xfcber")
    o.append("topic\n\n")
    o.append("help")
    o.append("valid-args")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]   help for root\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  arbitrary  "
        "     \n  completion      Generate the autocompletion script for the specified"
        " shell\n  exact1          \n  exact2          \n  exactvalid      \n  help    "
        "        Help about any command\n  legacy          \n  legacy-parent   \n "
        " matchall        \n  max2            \n  min1            \n  min2           "
        " \n  noargs          \n  noargs-valid    \n  nodup           \n  onlyvalid    "
        "   \n  onlyvalid-empty \n  range           \n\nFlags:\n  -h,"
        ' --help[=true|false]   help for root\n\nUse "root [command] --help" for more'
        " information about a command.\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_arbitrary")
    o.append(
        "Usage:\n  root arbitrary [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for arbitrary\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_exact1")
    o.append(
        "Usage:\n  root exact1 [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " exact1\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_exact2")
    o.append(
        "Usage:\n  root exact2 [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " exact2\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_exactvalid")
    o.append(
        "Usage:\n  root exactvalid [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for exactvalid\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_legacy-parent")
    o.append(
        "Usage:\n  root legacy-parent [flags]\n  root legacy-parent"
        " [command]\n\nAvailable Commands:\n  kid         \n\nFlags:\n  -h,"
        ' --help[=true|false]   help for legacy-parent\n\nUse "root legacy-parent'
        ' [command] --help" for more information about a command.\n'
    )
    o.append("help")
    o.append("validators")
    o.append("root_legacy-parent_kid")
    o.append(
        "Usage:\n  root legacy-parent kid [flags]\n\nFlags:\n  -h, --help[=true|false] "
        "  help for kid\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_legacy")
    o.append(
        "Usage:\n  root legacy [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " legacy\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_matchall")
    o.append(
        "Usage:\n  root matchall [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for matchall\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_max2")
    o.append(
        "Usage:\n  root max2 [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " max2\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_min1")
    o.append(
        "Usage:\n  root min1 [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " min1\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_min2")
    o.append(
        "Usage:\n  root min2 [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " min2\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_noargs-valid")
    o.append(
        "Usage:\n  root noargs-valid [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for noargs-valid\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_noargs")
    o.append(
        "Usage:\n  root noargs [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " noargs\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_nodup")
    o.append(
        "Usage:\n  root nodup [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " nodup\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_onlyvalid-empty")
    o.append(
        "Usage:\n  root onlyvalid-empty [flags]\n\nFlags:\n  -h, --help[=true|false]  "
        " help for onlyvalid-empty\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_onlyvalid")
    o.append(
        "Usage:\n  root onlyvalid [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
        " for onlyvalid\n"
    )
    o.append("help")
    o.append("validators")
    o.append("root_range")
    o.append(
        "Usage:\n  root range [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " range\n"
    )
    o.append("help")
    o.append("version")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n  completion "
        " Generate the autocompletion script for the specified shell\n  help       "
        " Help about any command\n  sub         \n  vsub        \n\nFlags:\n  -h,"
        " --help[=true|false]      help for root\n  -v, --version[=true|false]  "
        ' version for root\n\nUse "root [command] --help" for more information about a'
        " command.\n"
    )
    o.append("help")
    o.append("version")
    o.append("root_sub")
    o.append(
        "Usage:\n  root sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
        " sub\n"
    )
    o.append("help")
    o.append("version")
    o.append("root_vsub")
    o.append(
        "Usage:\n  root vsub [flags]\n\nFlags:\n  -h, --help[=true|false]      help for"
        " vsub\n  -v, --version[=true|false]   version for vsub\n"
    )
    o.append("help")
    o.append("version-empty-name")
    o.append("root")
    o.append(
        "Usage:\n   [flags]\n\nFlags:\n  -h, --help[=true|false]      help for this"
        " command\n  -v, --version[=true|false]   version for this command\n"
    )
    o.append("help")
    o.append("version-short-taken")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]      help for"
        " root\n  -v, --verbose[=true|false]   verbose\n      --version[=true|false]  "
        " version for root\n"
    )
    o.append("help")
    o.append("version-user-flag")
    o.append("root")
    o.append(
        "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]      help for"
        " root\n      --version[=true|false]   user version flag\n"
    )
    return o^
