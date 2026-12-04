"""GENERATED FILE - do not edit by hand.

Fang error goldens. Regenerate with `python3 -I tools/fang/gen_error_data.py`.
"""

from std.collections import List


def error_rows() -> List[String]:
    var o = List[String]()
    o.append("w0/plain/simple/error.golden")
    o.append("0")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.\n\n  Try"
        " --help for usage.\n\n"
    )
    o.append("w0/plain/with_examples/error.golden")
    o.append("0")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.\n\n  Try"
        " --help for usage.\n\n"
    )
    o.append("w30/plain/app/err-required-flags.golden")
    o.append("30")
    o.append('required flag(s) "token", "user" not set')
    o.append(
        '          \n   ERROR  \n          \n  Required flag(s) "token", \n  "user" not'
        " set.           \n\n"
    )
    o.append("w30/plain/app/err-runtime-long.golden")
    o.append("30")
    o.append(
        "something went wrong while doing the thing that was requested; the remote"
        " server answered with status 503 and asked us to retry later"
    )
    o.append(
        "          \n   ERROR  \n          \n  Something went wrong while\n  doing the"
        " thing that was  \n  requested; the remote     \n  server answered with     "
        " \n  status 503 and asked us to\n  retry later.              \n\n"
    )
    o.append("w30/plain/app/err-runtime-multiline.golden")
    o.append("30")
    o.append("error: first line\nsecond line of details\n\tindented third line")
    o.append(
        "          \n   ERROR  \n          \n  Error: first line         \n  second"
        " line of details    \n      indented third line.  \n\n"
    )
    o.append("w30/plain/app/err-unknown-command-suggest.golden")
    o.append("30")
    o.append('unknown command "sevre" for "app"\n\nDid you mean this?\n\tserve\n')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "sevre"   \n  for "app" '
        "                \n                            \n  Did you mean this?        \n"
        "      serve                 \n  .                         \n\n  Try --help for"
        " usage.\n\n"
    )
    o.append("w30/plain/app/err-unknown-flag.golden")
    o.append("30")
    o.append("unknown flag: --nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope.     \n\n  Try"
        " --help for usage.\n\n"
    )
    o.append("w30/plain/complete/error.golden")
    o.append("30")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-\n  nope.     "
        "                \n\n  Try --help for usage.\n\n"
    )
    o.append("w30/plain/simple/error.golden")
    o.append("30")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-\n  nope.     "
        "                \n\n  Try --help for usage.\n\n"
    )
    o.append("w30/plain/use_with_args/error.golden")
    o.append("30")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-\n  nope.     "
        "                \n\n  Try --help for usage.\n\n"
    )
    o.append("w30/plain/wide/error-unknown-command.golden")
    o.append("30")
    o.append('unknown command "一覧" for "wide"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "一覧" for\n  "wide".     '
        "              \n\n  Try --help for usage.\n\n"
    )
    o.append("w30/plain/with_examples/error.golden")
    o.append("30")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-\n  nope.     "
        "                \n\n  Try --help for usage.\n\n"
    )
    o.append("w30/plain/with_multiline_flag_descriptions/error.golden")
    o.append("30")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-\n  nope.     "
        "                \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-exact-args-too-many.golden")
    o.append("45")
    o.append("accepts 1 arg(s), received 2")
    o.append(
        "          \n   ERROR  \n          \n  Accepts 1 arg(s), received 2.           "
        " \n\n"
    )
    o.append("w45/plain/app/err-exact-args.golden")
    o.append("45")
    o.append("accepts 1 arg(s), received 0")
    o.append(
        "          \n   ERROR  \n          \n  Accepts 1 arg(s), received 0.           "
        " \n\n"
    )
    o.append("w45/plain/app/err-invalid-bool.golden")
    o.append("45")
    o.append('invalid argument "maybe" for "--tls" flag: must be true or false')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "maybe" for "--tls"    '
        " \n  flag: must be true or false.             \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-invalid-duration.golden")
    o.append("45")
    o.append(
        'invalid argument "soon" for "--timeout" flag: must be a duration like "30s" or'
        ' "5m"'
    )
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "soon" for "--timeout" '
        ' \n  flag: must be a duration like "30s" or   \n  "5m".                       '
        "             \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-invalid-float.golden")
    o.append("45")
    o.append('invalid argument "abc" for "--ratio" flag: must be a number')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "abc" for "--ratio"    '
        " \n  flag: must be a number.                  \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-invalid-intslice.golden")
    o.append("45")
    o.append(
        'invalid argument "1,x" for "--ports" flag: strconv.Atoi: parsing "x": invalid'
        " syntax"
    )
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "1,x" for "--ports"    '
        ' \n  flag: strconv.Atoi: parsing "x": invalid \n  syntax.                     '
        "             \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-invalid-uint.golden")
    o.append("45")
    o.append(
        'invalid argument "-1" for "--retries" flag: must be a non-negative integer'
    )
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "-1" for "--retries"   '
        " \n  flag: must be a non-negative integer.    \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-max-args.golden")
    o.append("45")
    o.append("accepts at most 1 arg(s), received 2")
    o.append(
        "          \n   ERROR  \n          \n  Accepts at most 1 arg(s), received 2.   "
        " \n\n"
    )
    o.append("w45/plain/app/err-min-args.golden")
    o.append("45")
    o.append("requires at least 2 arg(s), only received 1")
    o.append(
        "          \n   ERROR  \n          \n  Requires at least 2 arg(s), only"
        " received\n  1.                                       \n\n"
    )
    o.append("w45/plain/app/err-mutually-exclusive.golden")
    o.append("45")
    o.append(
        "if any flags in the group [json yaml] are set none of the others can be; [json"
        " yaml] were all set"
    )
    o.append(
        "          \n   ERROR  \n          \n  If any flags in the group [json yaml]"
        " are\n  set none of the others can be; [json     \n  yaml] were all set.      "
        "                \n\n"
    )
    o.append("w45/plain/app/err-needs-arg-long.golden")
    o.append("45")
    o.append("flag needs an argument: --config")
    o.append(
        "          \n   ERROR  \n          \n  Flag needs an argument: --config.       "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-needs-arg-short.golden")
    o.append("45")
    o.append("flag needs an argument: 'c' in -c")
    o.append(
        "          \n   ERROR  \n          \n  Flag needs an argument: 'c' in -c.      "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-no-args.golden")
    o.append("45")
    o.append('unknown command "x" for "app none"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "x" for "app none".     '
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-only-valid-args.golden")
    o.append("45")
    o.append('invalid argument "purple" for "app pick"')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "purple" for "app'
        ' pick".\n\n  Try --help for usage.\n\n'
    )
    o.append("w45/plain/app/err-range-args.golden")
    o.append("45")
    o.append("accepts between 0 and 1 arg(s), received 2")
    o.append(
        "          \n   ERROR  \n          \n  Accepts between 0 and 1 arg(s), received"
        " \n  2.                                       \n\n"
    )
    o.append("w45/plain/app/err-required-flags.golden")
    o.append("45")
    o.append('required flag(s) "token", "user" not set')
    o.append(
        '          \n   ERROR  \n          \n  Required flag(s) "token", "user" not'
        " set.\n\n"
    )
    o.append("w45/plain/app/err-required-together.golden")
    o.append("45")
    o.append(
        "if any flags in the group [cert key] are set they must all be set; missing"
        " [key]"
    )
    o.append(
        "          \n   ERROR  \n          \n  If any flags in the group [cert key] are"
        " \n  set they must all be set; missing [key]. \n\n"
    )
    o.append("w45/plain/app/err-runtime-empty.golden")
    o.append("45")
    o.append("")
    o.append(
        "          \n   ERROR  \n          \n  .                                       "
        " \n\n"
    )
    o.append("w45/plain/app/err-runtime-long.golden")
    o.append("45")
    o.append(
        "something went wrong while doing the thing that was requested; the remote"
        " server answered with status 503 and asked us to retry later"
    )
    o.append(
        "          \n   ERROR  \n          \n  Something went wrong while doing the    "
        " \n  thing that was requested; the remote     \n  server answered with status"
        " 503 and asked\n  us to retry later.                       \n\n"
    )
    o.append("w45/plain/app/err-runtime-multiline.golden")
    o.append("45")
    o.append("error: first line\nsecond line of details\n\tindented third line")
    o.append(
        "          \n   ERROR  \n          \n  Error: first line                       "
        " \n  second line of details                   \n      indented third line.    "
        "             \n\n"
    )
    o.append("w45/plain/app/err-runtime-usage-prefix.golden")
    o.append("45")
    o.append('invalid argument "x": must be a number')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "x": must be a number. '
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-unknown-command-nosuggest.golden")
    o.append("45")
    o.append('unknown command "zzz" for "app"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "zzz" for "app".        '
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-unknown-command-prefix.golden")
    o.append("45")
    o.append('unknown command "pi" for "app"\n\nDid you mean this?\n\tdb\n\tpick\n')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "pi" for "app"          '
        " \n                                           \n  Did you mean this?          "
        "             \n      db                                   \n      pick        "
        "                         \n  .                                        \n\n "
        " Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-unknown-command-suggest.golden")
    o.append("45")
    o.append('unknown command "sevre" for "app"\n\nDid you mean this?\n\tserve\n')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "sevre" for "app"       '
        " \n                                           \n  Did you mean this?          "
        "             \n      serve                                \n  .               "
        "                         \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-unknown-flag.golden")
    o.append("45")
    o.append("unknown flag: --nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope.                   "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-unknown-shorthand-cluster.golden")
    o.append("45")
    o.append("unknown shorthand flag: 'x' in -x")
    o.append(
        "          \n   ERROR  \n          \n  Unknown shorthand flag: 'x' in -x.      "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/app/err-unknown-shorthand.golden")
    o.append("45")
    o.append("unknown shorthand flag: 'x' in -x")
    o.append(
        "          \n   ERROR  \n          \n  Unknown shorthand flag: 'x' in -x.      "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/complete/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/simple/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/use_with_args/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/wide/error-unknown-command.golden")
    o.append("45")
    o.append('unknown command "一覧" for "wide"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "一覧" for "wide".      '
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/with_command_groups/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/with_examples/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/with_flags/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/with_multiline_flag_descriptions/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/with_subcommands/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/with_version_and_hash/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/without_completions/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w45/plain/without_manpage/error.golden")
    o.append("45")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-exact-args-too-many.golden")
    o.append("80")
    o.append("accepts 1 arg(s), received 2")
    o.append(
        "          \n   ERROR  \n          \n  Accepts 1 arg(s), received 2.           "
        "                                    \n\n"
    )
    o.append("w80/plain/app/err-exact-args.golden")
    o.append("80")
    o.append("accepts 1 arg(s), received 0")
    o.append(
        "          \n   ERROR  \n          \n  Accepts 1 arg(s), received 0.           "
        "                                    \n\n"
    )
    o.append("w80/plain/app/err-invalid-bool.golden")
    o.append("80")
    o.append('invalid argument "maybe" for "--tls" flag: must be true or false')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "maybe" for "--tls"'
        " flag: must be true or false.           \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-invalid-duration.golden")
    o.append("80")
    o.append(
        'invalid argument "soon" for "--timeout" flag: must be a duration like "30s" or'
        ' "5m"'
    )
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "soon" for "--timeout"'
        ' flag: must be a duration like "30s" \n  or "5m".                             '
        "                                       \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-invalid-float.golden")
    o.append("80")
    o.append('invalid argument "abc" for "--ratio" flag: must be a number')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "abc" for "--ratio"'
        " flag: must be a number.                \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-invalid-intslice.golden")
    o.append("80")
    o.append(
        'invalid argument "1,x" for "--ports" flag: strconv.Atoi: parsing "x": invalid'
        " syntax"
    )
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "1,x" for "--ports"'
        ' flag: strconv.Atoi: parsing "x":       \n  invalid syntax.                   '
        "                                          \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-invalid-uint.golden")
    o.append("80")
    o.append(
        'invalid argument "-1" for "--retries" flag: must be a non-negative integer'
    )
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "-1" for "--retries"'
        " flag: must be a non-negative integer. \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-max-args.golden")
    o.append("80")
    o.append("accepts at most 1 arg(s), received 2")
    o.append(
        "          \n   ERROR  \n          \n  Accepts at most 1 arg(s), received 2.   "
        "                                    \n\n"
    )
    o.append("w80/plain/app/err-min-args.golden")
    o.append("80")
    o.append("requires at least 2 arg(s), only received 1")
    o.append(
        "          \n   ERROR  \n          \n  Requires at least 2 arg(s), only"
        " received 1.                                \n\n"
    )
    o.append("w80/plain/app/err-mutually-exclusive.golden")
    o.append("80")
    o.append(
        "if any flags in the group [json yaml] are set none of the others can be; [json"
        " yaml] were all set"
    )
    o.append(
        "          \n   ERROR  \n          \n  If any flags in the group [json yaml]"
        " are set none of the others can be;    \n  [json yaml] were all set.          "
        "                                         \n\n"
    )
    o.append("w80/plain/app/err-needs-arg-long.golden")
    o.append("80")
    o.append("flag needs an argument: --config")
    o.append(
        "          \n   ERROR  \n          \n  Flag needs an argument: --config.       "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-needs-arg-short.golden")
    o.append("80")
    o.append("flag needs an argument: 'c' in -c")
    o.append(
        "          \n   ERROR  \n          \n  Flag needs an argument: 'c' in -c.      "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-no-args.golden")
    o.append("80")
    o.append('unknown command "x" for "app none"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "x" for "app none".     '
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-only-valid-args.golden")
    o.append("80")
    o.append('invalid argument "purple" for "app pick"')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "purple" for "app'
        ' pick".                                   \n\n  Try --help for usage.\n\n'
    )
    o.append("w80/plain/app/err-range-args.golden")
    o.append("80")
    o.append("accepts between 0 and 1 arg(s), received 2")
    o.append(
        "          \n   ERROR  \n          \n  Accepts between 0 and 1 arg(s), received"
        " 2.                                 \n\n"
    )
    o.append("w80/plain/app/err-required-flags.golden")
    o.append("80")
    o.append('required flag(s) "token", "user" not set')
    o.append(
        '          \n   ERROR  \n          \n  Required flag(s) "token", "user" not'
        " set.                                   \n\n"
    )
    o.append("w80/plain/app/err-required-together.golden")
    o.append("80")
    o.append(
        "if any flags in the group [cert key] are set they must all be set; missing"
        " [key]"
    )
    o.append(
        "          \n   ERROR  \n          \n  If any flags in the group [cert key] are"
        " set they must all be set; missing  \n  [key].                                "
        "                                      \n\n"
    )
    o.append("w80/plain/app/err-runtime-empty.golden")
    o.append("80")
    o.append("")
    o.append(
        "          \n   ERROR  \n          \n  .                                       "
        "                                    \n\n"
    )
    o.append("w80/plain/app/err-runtime-long.golden")
    o.append("80")
    o.append(
        "something went wrong while doing the thing that was requested; the remote"
        " server answered with status 503 and asked us to retry later"
    )
    o.append(
        "          \n   ERROR  \n          \n  Something went wrong while doing the"
        " thing that was requested; the remote   \n  server answered with status 503"
        " and asked us to retry later.                \n\n"
    )
    o.append("w80/plain/app/err-runtime-multiline.golden")
    o.append("80")
    o.append("error: first line\nsecond line of details\n\tindented third line")
    o.append(
        "          \n   ERROR  \n          \n  Error: first line                       "
        "                                    \n  second line of details                "
        "                                      \n      indented third line.            "
        "                                        \n\n"
    )
    o.append("w80/plain/app/err-runtime-usage-prefix.golden")
    o.append("80")
    o.append('invalid argument "x": must be a number')
    o.append(
        '          \n   ERROR  \n          \n  Invalid argument "x": must be a number. '
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-unknown-command-nosuggest.golden")
    o.append("80")
    o.append('unknown command "zzz" for "app"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "zzz" for "app".        '
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-unknown-command-prefix.golden")
    o.append("80")
    o.append('unknown command "pi" for "app"\n\nDid you mean this?\n\tdb\n\tpick\n')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "pi" for "app"          '
        "                                    \n                                        "
        "                                      \n  Did you mean this?                  "
        "                                        \n      db                            "
        "                                          \n      pick                        "
        "                                            \n  .                             "
        "                                              \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-unknown-command-suggest.golden")
    o.append("80")
    o.append('unknown command "sevre" for "app"\n\nDid you mean this?\n\tserve\n')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "sevre" for "app"       '
        "                                    \n                                        "
        "                                      \n  Did you mean this?                  "
        "                                        \n      serve                         "
        "                                          \n  .                               "
        "                                            \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-unknown-flag.golden")
    o.append("80")
    o.append("unknown flag: --nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope.                   "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-unknown-shorthand-cluster.golden")
    o.append("80")
    o.append("unknown shorthand flag: 'x' in -x")
    o.append(
        "          \n   ERROR  \n          \n  Unknown shorthand flag: 'x' in -x.      "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/app/err-unknown-shorthand.golden")
    o.append("80")
    o.append("unknown shorthand flag: 'x' in -x")
    o.append(
        "          \n   ERROR  \n          \n  Unknown shorthand flag: 'x' in -x.      "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/complete/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/simple/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/use_with_args/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/wide/error-unknown-command.golden")
    o.append("80")
    o.append('unknown command "一覧" for "wide"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "一覧" for "wide".        '
        "                                  \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/with_command_groups/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/with_examples/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/with_flags/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/with_multiline_flag_descriptions/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/with_subcommands/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/with_version_and_hash/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/without_completions/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("w80/plain/without_manpage/error.golden")
    o.append("80")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                    \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/app/err-required-flags.golden")
    o.append("120")
    o.append('required flag(s) "token", "user" not set')
    o.append(
        '          \n   ERROR  \n          \n  Required flag(s) "token", "user" not'
        " set.                                                                         "
        "  \n\n"
    )
    o.append("wdefault/plain/app/err-runtime-long.golden")
    o.append("120")
    o.append(
        "something went wrong while doing the thing that was requested; the remote"
        " server answered with status 503 and asked us to retry later"
    )
    o.append(
        "          \n   ERROR  \n          \n  Something went wrong while doing the"
        " thing that was requested; the remote server answered with status 503 and"
        " asked \n  us to retry later.                                                 "
        "                                                 \n\n"
    )
    o.append("wdefault/plain/app/err-runtime-multiline.golden")
    o.append("120")
    o.append("error: first line\nsecond line of details\n\tindented third line")
    o.append(
        "          \n   ERROR  \n          \n  Error: first line                       "
        "                                                                            \n"
        "  second line of details                                                      "
        "                                        \n      indented third line.          "
        "                                                                              "
        "    \n\n"
    )
    o.append("wdefault/plain/app/err-unknown-command-suggest.golden")
    o.append("120")
    o.append('unknown command "sevre" for "app"\n\nDid you mean this?\n\tserve\n')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "sevre" for "app"       '
        "                                                                            \n"
        "                                                                              "
        "                                        \n  Did you mean this?                "
        "                                                                              "
        "    \n      serve                                                             "
        "                                              \n  .                           "
        "                                                                              "
        "          \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/app/err-unknown-flag.golden")
    o.append("120")
    o.append("unknown flag: --nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope.                   "
        "                                                                           "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/complete/error.golden")
    o.append("120")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                                                           "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/simple/error.golden")
    o.append("120")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                                                           "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/use_with_args/error.golden")
    o.append("120")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                                                           "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/wide/error-unknown-command.golden")
    o.append("120")
    o.append('unknown command "一覧" for "wide"')
    o.append(
        '          \n   ERROR  \n          \n  Unknown command "一覧" for "wide".        '
        "                                                                          \n\n"
        "  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/with_examples/error.golden")
    o.append("120")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                                                           "
        " \n\n  Try --help for usage.\n\n"
    )
    o.append("wdefault/plain/with_multiline_flag_descriptions/error.golden")
    o.append("120")
    o.append("unknown flag: --nope-nope-nope")
    o.append(
        "          \n   ERROR  \n          \n  Unknown flag: --nope-nope-nope.         "
        "                                                                           "
        " \n\n  Try --help for usage.\n\n"
    )
    return o^
