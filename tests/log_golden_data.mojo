"""GENERATED FILE - do not edit by hand.

Golden outputs for the tui.log tests (tests/goldens/log, upstream
charmbracelet/log@394fd9b, decision D16). Regenerate with
`python3 -I tools/log/gen_golden_data.py`."""

from std.collections import List


def goldens_record() -> List[String]:
    var o = List[String]()
    o.append("record/all_elements_order/json.notty")
    o.append(
        '{"time":"2023/09/14'
        ' 13:45:30","level":"warn","caller":"file.go:1","prefix":"pre","msg":"msg","a":1,"b":2}\n'
    )
    o.append("record/all_elements_order/logfmt.notty")
    o.append(
        'time="2023/09/14 13:45:30" level=warn caller=file.go:1 prefix=pre msg=msg a=1'
        " b=2\n"
    )
    o.append("record/all_elements_order/text.notty")
    o.append("2023/09/14 13:45:30 WARN  <file.go:1> pre: msg a=1 b=2\n")
    o.append("record/all_elements_order/text.truecolor")
    o.append(
        "2023/09/14 13:45:30 \x1b[1;38;5;192mWARN\x1b[m  \x1b[2m<file.go:1>\x1b[m"
        " \x1b[1;2mpre:\x1b[m msg \x1b[2ma\x1b[m\x1b[2m=\x1b[m1"
        " \x1b[2mb\x1b[m\x1b[2m=\x1b[m2\n"
    )
    o.append("record/caller/json.notty")
    o.append('{"level":"info","caller":"file.go:1","msg":"info"}\n')
    o.append("record/caller/logfmt.notty")
    o.append("level=info caller=file.go:1 msg=info\n")
    o.append("record/caller/text.notty")
    o.append("INFO  <file.go:1> info\n")
    o.append("record/caller/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  \x1b[2m<file.go:1>\x1b[m info\n")
    o.append("record/caller_custom_formatter/json.notty")
    o.append('{"level":"info","caller":"foo","msg":"hi"}\n')
    o.append("record/caller_custom_formatter/logfmt.notty")
    o.append("level=info caller=foo msg=hi\n")
    o.append("record/caller_custom_formatter/text.notty")
    o.append("INFO  <foo> hi\n")
    o.append("record/caller_custom_formatter/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  \x1b[2m<foo>\x1b[m hi\n")
    o.append("record/caller_empty_formatter/json.notty")
    o.append('{"level":"info","caller":"","msg":"hi"}\n')
    o.append("record/caller_empty_formatter/logfmt.notty")
    o.append("level=info caller= msg=hi\n")
    o.append("record/caller_empty_formatter/text.notty")
    o.append("INFO  <> hi\n")
    o.append("record/caller_empty_formatter/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  \x1b[2m<>\x1b[m hi\n")
    o.append("record/custom_level_unstyled/json.notty")
    o.append('{"msg":"foo"}\n{"msg":"bar","k":"v"}\n')
    o.append("record/custom_level_unstyled/logfmt.notty")
    o.append("msg=foo\nmsg=bar k=v\n")
    o.append("record/custom_level_unstyled/text.notty")
    o.append("foo\nbar k=v\n")
    o.append("record/custom_level_unstyled/text.truecolor")
    o.append("foo\nbar \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("record/duplicate_keys/json.notty")
    o.append('{"level":"info","msg":"m","k":1,"k":2,"k":3}\n')
    o.append("record/duplicate_keys/logfmt.notty")
    o.append("level=info msg=m k=1 k=2 k=3\n")
    o.append("record/duplicate_keys/text.notty")
    o.append("INFO  m k=1 k=2 k=3\n")
    o.append("record/duplicate_keys/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[m1"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[m2 \x1b[2mk\x1b[m\x1b[2m=\x1b[m3\n"
    )
    o.append("record/empty_key/json.notty")
    o.append('{"level":"info","msg":"m","":"v","k":"w"}\n')
    o.append("record/empty_key/logfmt.notty")
    o.append("level=info msg=m k=w\n")
    o.append("record/empty_key/text.notty")
    o.append("INFO  m k=w\n")
    o.append("record/empty_key/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[mw\n")
    o.append("record/empty_message/json.notty")
    o.append('{"level":"info"}\n')
    o.append("record/empty_message/logfmt.notty")
    o.append("level=info\n")
    o.append("record/empty_message/text.notty")
    o.append("INFO \n")
    o.append("record/empty_message/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m \n")
    o.append("record/empty_message_fields/json.notty")
    o.append('{"level":"info","foo":"bar"}\n')
    o.append("record/empty_message_fields/logfmt.notty")
    o.append("level=info foo=bar\n")
    o.append("record/empty_message_fields/text.notty")
    o.append("INFO  foo=bar\n")
    o.append("record/empty_message_fields/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  \x1b[2mfoo\x1b[m\x1b[2m=\x1b[mbar\n")
    o.append("record/empty_value/json.notty")
    o.append('{"level":"info","msg":"m","k":"","k2":"v"}\n')
    o.append("record/empty_value/logfmt.notty")
    o.append("level=info msg=m k= k2=v\n")
    o.append("record/empty_value/text.notty")
    o.append('INFO  m k="" k2=v\n')
    o.append("record/empty_value/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[m""'
        " \x1b[2mk2\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("record/fields_order/json.notty")
    o.append('{"level":"info","msg":"m","x":1,"y":2,"z":3}\n')
    o.append("record/fields_order/logfmt.notty")
    o.append("level=info msg=m x=1 y=2 z=3\n")
    o.append("record/fields_order/text.notty")
    o.append("INFO  m x=1 y=2 z=3\n")
    o.append("record/fields_order/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mx\x1b[m\x1b[2m=\x1b[m1"
        " \x1b[2my\x1b[m\x1b[2m=\x1b[m2 \x1b[2mz\x1b[m\x1b[2m=\x1b[m3\n"
    )
    o.append("record/formatter_unknown_falls_back_to_text/json.notty")
    o.append("INFO  m k=v\n")
    o.append("record/formatter_unknown_falls_back_to_text/logfmt.notty")
    o.append("INFO  m k=v\n")
    o.append("record/formatter_unknown_falls_back_to_text/text.notty")
    o.append("INFO  m k=v\n")
    o.append("record/formatter_unknown_falls_back_to_text/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("record/key_special_chars/json.notty")
    o.append(
        '{"level":"info","msg":"m","a'
        ' b":"v"}\n{"level":"info","msg":"m","a=b":"v"}\n{"level":"info","msg":"m","q\\"":"v"}\n{"level":"info","msg":"m","t\\tab":"v"}\n{"level":"info","msg":"m","ключ":"v"}\n'
    )
    o.append("record/key_special_chars/logfmt.notty")
    o.append(
        "level=info msg=m ab=v\nlevel=info msg=m ab=v\nlevel=info msg=m q=v\nlevel=info"
        " msg=m tab=v\nlevel=info msg=m ключ=v\n"
    )
    o.append("record/key_special_chars/text.notty")
    o.append(
        'INFO  m a b=v\nINFO  m a=b=v\nINFO  m q"=v\nINFO  m t    ab=v\nINFO  m'
        " ключ=v\n"
    )
    o.append("record/key_special_chars/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2ma"
        " b\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;86mINFO\x1b[m  m"
        " \x1b[2ma=b\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;86mINFO\x1b[m  m"
        ' \x1b[2mq"\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mt   '
        " ab\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;86mINFO\x1b[m  m"
        " \x1b[2mключ\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("record/key_types/json.notty")
    o.append(
        '{"level":"info","msg":"m","1":"a","true":"b","ekey":"c","stringer:k":"d","<nil>":"e","1.5":"f"}\n'
    )
    o.append("record/key_types/logfmt.notty")
    o.append("level=info msg=m 1=a true=b ekey=c stringer:k=d <nil>=e 1.5=f\n")
    o.append("record/key_types/text.notty")
    o.append("INFO  m 1=a true=b ekey=c stringer:k=d <nil>=e 1.5=f\n")
    o.append("record/key_types/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2m1\x1b[m\x1b[2m=\x1b[ma"
        " \x1b[2mtrue\x1b[m\x1b[2m=\x1b[mb \x1b[2mekey\x1b[m\x1b[2m=\x1b[mc"
        " \x1b[2mstringer:k\x1b[m\x1b[2m=\x1b[md \x1b[2m<nil>\x1b[m\x1b[2m=\x1b[me"
        " \x1b[2m1.5\x1b[m\x1b[2m=\x1b[mf\n"
    )
    o.append("record/level_999/json.notty")
    o.append('{"msg":"p"}\n')
    o.append("record/level_999/logfmt.notty")
    o.append("msg=p\n")
    o.append("record/level_999/text.notty")
    o.append("p\n")
    o.append("record/level_999/text.truecolor")
    o.append("p\n")
    o.append("record/level_filter_default/json.notty")
    o.append('{"level":"info","msg":"i"}\n')
    o.append("record/level_filter_default/logfmt.notty")
    o.append("level=info msg=i\n")
    o.append("record/level_filter_default/text.notty")
    o.append("INFO  i\n")
    o.append("record/level_filter_default/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  i\n")
    o.append("record/level_minus_999/json.notty")
    o.append('{"level":"info","msg":"x"}\n{"msg":"low"}\n')
    o.append("record/level_minus_999/logfmt.notty")
    o.append("level=info msg=x\nmsg=low\n")
    o.append("record/level_minus_999/text.notty")
    o.append("INFO  x\nlow\n")
    o.append("record/level_minus_999/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  x\nlow\n")
    o.append("record/levels_all/json.notty")
    o.append(
        '{"level":"debug","msg":"debug"}\n{"level":"info","msg":"info"}\n{"level":"warn","msg":"warn"}\n{"level":"error","msg":"error"}\n{"msg":"print"}\n'
    )
    o.append("record/levels_all/logfmt.notty")
    o.append(
        "level=debug msg=debug\nlevel=info msg=info\nlevel=warn msg=warn\nlevel=error"
        " msg=error\nmsg=print\n"
    )
    o.append("record/levels_all/text.notty")
    o.append("DEBUG debug\nINFO  info\nWARN  warn\nERROR error\nprint\n")
    o.append("record/levels_all/text.truecolor")
    o.append(
        "\x1b[1;38;5;63mDEBUG\x1b[m debug\n\x1b[1;38;5;86mINFO\x1b[m "
        " info\n\x1b[1;38;5;192mWARN\x1b[m  warn\n\x1b[1;38;5;204mERROR\x1b[m"
        " error\nprint\n"
    )
    o.append("record/logf_variants/json.notty")
    o.append(
        '{"level":"debug","msg":"d x"}\n{"level":"info","msg":"i'
        ' 1"}\n{"level":"warn","msg":"w [1]"}\n{"level":"error","msg":"e'
        ' \\"q\\""}\n{"level":"info","msg":"a=2"}\n'
    )
    o.append("record/logf_variants/logfmt.notty")
    o.append(
        'level=debug msg="d x"\nlevel=info msg="i 1"\nlevel=warn msg="w'
        ' [1]"\nlevel=error msg="e \\"q\\""\nlevel=info msg="a=2"\n'
    )
    o.append("record/logf_variants/text.notty")
    o.append('DEBUG d x\nINFO  i 1\nWARN  w [1]\nERROR e "q"\nINFO  a=2\n')
    o.append("record/logf_variants/text.truecolor")
    o.append(
        "\x1b[1;38;5;63mDEBUG\x1b[m d x\n\x1b[1;38;5;86mINFO\x1b[m  i"
        " 1\n\x1b[1;38;5;192mWARN\x1b[m  w [1]\n\x1b[1;38;5;204mERROR\x1b[m e"
        ' "q"\n\x1b[1;38;5;86mINFO\x1b[m  a=2\n'
    )
    o.append("record/message_controls/json.notty")
    o.append('{"level":"info","msg":"a\\tb \\"q\\" \\u0001 \\u001b[1mB\\u001b[0m"}\n')
    o.append("record/message_controls/logfmt.notty")
    o.append('level=info msg="a\\tb \\"q\\" \\u0001 \\u001b[1mB\\u001b[0m"\n')
    o.append("record/message_controls/text.ansi256")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  a    b "q" \x01 \x1b[1mB\x1b[m\n')
    o.append("record/message_controls/text.notty")
    o.append('INFO  a    b "q" \x01 B\n')
    o.append("record/message_controls/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  a    b "q" \x01 \x1b[1mB\x1b[0m\n')
    o.append("record/message_emoji/json.notty")
    o.append('{"level":"info","msg":"👍 🐱"}\n')
    o.append("record/message_emoji/logfmt.notty")
    o.append('level=info msg="👍 🐱"\n')
    o.append("record/message_emoji/text.notty")
    o.append("INFO  👍 🐱\n")
    o.append("record/message_emoji/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  👍 🐱\n")
    o.append("record/message_only/json.notty")
    o.append('{"level":"info","msg":"info"}\n')
    o.append("record/message_only/logfmt.notty")
    o.append("level=info msg=info\n")
    o.append("record/message_only/text.notty")
    o.append("INFO  info\n")
    o.append("record/message_only/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  info\n")
    o.append("record/multiline_empty_middle/json.notty")
    o.append('{"level":"info","msg":"m","k":"a\\n\\nb"}\n')
    o.append("record/multiline_empty_middle/logfmt.notty")
    o.append('level=info msg=m k="a\\n\\nb"\n')
    o.append("record/multiline_empty_middle/text.notty")
    o.append("INFO  m\n  k=\n  │ a\n  │ \n  │ b\n")
    o.append("record/multiline_empty_middle/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[ma\n\x1b[2m  │ \x1b[m\n\x1b[2m  │ \x1b[mb\n"
    )
    o.append("record/multiline_first_field/json.notty")
    o.append('{"k":"a\\nb"}\n')
    o.append("record/multiline_first_field/logfmt.notty")
    o.append('k="a\\nb"\n')
    o.append("record/multiline_first_field/text.notty")
    o.append("\n  k=\n  │ a\n  │ b\n")
    o.append("record/multiline_first_field/text.truecolor")
    o.append(
        "\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │ \x1b[ma\n\x1b[2m  │ \x1b[mb\n"
    )
    o.append("record/multiline_last/json.notty")
    o.append('{"level":"error","msg":"info","key1":"val1\\nval2"}\n')
    o.append("record/multiline_last/logfmt.notty")
    o.append('level=error msg=info key1="val1\\nval2"\n')
    o.append("record/multiline_last/text.notty")
    o.append("ERROR info\n  key1=\n  │ val1\n  │ val2\n")
    o.append("record/multiline_last/text.truecolor")
    o.append(
        "\x1b[1;38;5;204mERROR\x1b[m info\n  \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m "
        " │ \x1b[mval1\n\x1b[2m  │ \x1b[mval2\n"
    )
    o.append("record/multiline_message/json.notty")
    o.append('{"level":"info","msg":"line1\\nline2","k":"v"}\n')
    o.append("record/multiline_message/logfmt.notty")
    o.append('level=info msg="line1\\nline2" k=v\n')
    o.append("record/multiline_message/text.notty")
    o.append("INFO  line1\nline2 k=v\n")
    o.append("record/multiline_message/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  line1\nline2 \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("record/multiline_middle/json.notty")
    o.append('{"level":"info","msg":"m","k1":"a\\nb","k2":"v"}\n')
    o.append("record/multiline_middle/logfmt.notty")
    o.append('level=info msg=m k1="a\\nb" k2=v\n')
    o.append("record/multiline_middle/text.notty")
    o.append("INFO  m\n  k1=\n  │ a\n  │ b\n k2=v\n")
    o.append("record/multiline_middle/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[ma\n\x1b[2m  │ \x1b[mb\n \x1b[2mk2\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("record/multiline_odd_missing/json.notty")
    o.append('{"level":"info","msg":"m","k":"a\\nb","dangling":"missing value"}\n')
    o.append("record/multiline_odd_missing/logfmt.notty")
    o.append('level=info msg=m k="a\\nb" dangling="missing value"\n')
    o.append("record/multiline_odd_missing/text.notty")
    o.append('INFO  m\n  k=\n  │ a\n  │ b\n dangling="missing value"\n')
    o.append("record/multiline_odd_missing/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        ' \x1b[ma\n\x1b[2m  │ \x1b[mb\n \x1b[2mdangling\x1b[m\x1b[2m=\x1b[m"missing'
        ' value"\n'
    )
    o.append("record/multiline_only_newline/json.notty")
    o.append('{"level":"info","msg":"m","k":"\\n"}\n')
    o.append("record/multiline_only_newline/logfmt.notty")
    o.append('level=info msg=m k="\\n"\n')
    o.append("record/multiline_only_newline/text.notty")
    o.append("INFO  m\n  k=\n  │ \n\n")
    o.append("record/multiline_only_newline/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\n\n"
    )
    o.append("record/multiline_quotes_and_tabs/json.notty")
    o.append('{"level":"info","msg":"m","k":"say \\"a\\"\\n\\tb\\u0001"}\n')
    o.append("record/multiline_quotes_and_tabs/logfmt.notty")
    o.append('level=info msg=m k="say \\"a\\"\\n\\tb\\u0001"\n')
    o.append("record/multiline_quotes_and_tabs/text.notty")
    o.append('INFO  m\n  k=\n  │ say "a"\n  │ \\tb\\x01\n')
    o.append("record/multiline_quotes_and_tabs/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        ' \x1b[msay "a"\n\x1b[2m  │ \x1b[m\\tb\\x01\n'
    )
    o.append("record/multiline_trailing_newline/json.notty")
    o.append('{"level":"info","msg":"m","k":"a\\nb\\n"}\n')
    o.append("record/multiline_trailing_newline/logfmt.notty")
    o.append('level=info msg=m k="a\\nb\\n"\n')
    o.append("record/multiline_trailing_newline/text.notty")
    o.append("INFO  m\n  k=\n  │ a\n  │ b\n\n")
    o.append("record/multiline_trailing_newline/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[ma\n\x1b[2m  │ \x1b[mb\n\n"
    )
    o.append("record/multiline_trailing_newline_more/json.notty")
    o.append('{"level":"info","msg":"m","k":"a\\nb\\n","k2":"v"}\n')
    o.append("record/multiline_trailing_newline_more/logfmt.notty")
    o.append('level=info msg=m k="a\\nb\\n" k2=v\n')
    o.append("record/multiline_trailing_newline_more/text.notty")
    o.append("INFO  m\n  k=\n  │ a\n  │ b\n k2=v\n")
    o.append("record/multiline_trailing_newline_more/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[ma\n\x1b[2m  │ \x1b[mb\n \x1b[2mk2\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("record/multiline_two_blocks/json.notty")
    o.append('{"level":"info","msg":"m","k1":"a\\nb","k2":"c\\nd","k3":"e"}\n')
    o.append("record/multiline_two_blocks/logfmt.notty")
    o.append('level=info msg=m k1="a\\nb" k2="c\\nd" k3=e\n')
    o.append("record/multiline_two_blocks/text.notty")
    o.append("INFO  m\n  k1=\n  │ a\n  │ b\n\n  k2=\n  │ c\n  │ d\n k3=e\n")
    o.append("record/multiline_two_blocks/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mk1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[ma\n\x1b[2m  │ \x1b[mb\n\n  \x1b[2mk2\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[mc\n\x1b[2m  │ \x1b[md\n \x1b[2mk3\x1b[m\x1b[2m=\x1b[me\n"
    )
    o.append("record/nil_message/json.notty")
    o.append('{"level":"info"}\n{"level":"info","k":"v"}\n')
    o.append("record/nil_message/logfmt.notty")
    o.append("level=info\nlevel=info k=v\n")
    o.append("record/nil_message/text.notty")
    o.append("INFO \nINFO  k=v\n")
    o.append("record/nil_message/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m \n\x1b[1;38;5;86mINFO\x1b[m "
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("record/non_string_message/json.notty")
    o.append(
        '{"level":"info","msg":"42"}\n{"level":"info","msg":"boom"}\n{"level":"info","msg":"[1'
        ' 2]"}\n'
    )
    o.append("record/non_string_message/logfmt.notty")
    o.append('level=info msg=42\nlevel=info msg=boom\nlevel=info msg="[1 2]"\n')
    o.append("record/non_string_message/text.notty")
    o.append("INFO  42\nINFO  boom\nINFO  [1 2]\n")
    o.append("record/non_string_message/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  42\n\x1b[1;38;5;86mINFO\x1b[m "
        " boom\n\x1b[1;38;5;86mINFO\x1b[m  [1 2]\n"
    )
    o.append("record/odd_kvs/json.notty")
    o.append('{"level":"info","msg":"info","key1":"val1","key2":"missing value"}\n')
    o.append("record/odd_kvs/logfmt.notty")
    o.append('level=info msg=info key1=val1 key2="missing value"\n')
    o.append("record/odd_kvs/text.notty")
    o.append('INFO  info key1=val1 key2="missing value"\n')
    o.append("record/odd_kvs/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  info \x1b[2mkey1\x1b[m\x1b[2m=\x1b[mval1"
        ' \x1b[2mkey2\x1b[m\x1b[2m=\x1b[m"missing value"\n'
    )
    o.append("record/odd_kvs_single/json.notty")
    o.append('{"level":"info","msg":"info","baz":"missing value"}\n')
    o.append("record/odd_kvs_single/logfmt.notty")
    o.append('level=info msg=info baz="missing value"\n')
    o.append("record/odd_kvs_single/text.notty")
    o.append('INFO  info baz="missing value"\n')
    o.append("record/odd_kvs_single/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  info \x1b[2mbaz\x1b[m\x1b[2m=\x1b[m"missing'
        ' value"\n'
    )
    o.append("record/odd_logger_fields/json.notty")
    o.append('{"level":"info","msg":"m","a":"missing value","b":"c"}\n')
    o.append("record/odd_logger_fields/logfmt.notty")
    o.append('level=info msg=m a="missing value" b=c\n')
    o.append("record/odd_logger_fields/text.notty")
    o.append('INFO  m a="missing value" b=c\n')
    o.append("record/odd_logger_fields/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2ma\x1b[m\x1b[2m=\x1b[m"missing value"'
        " \x1b[2mb\x1b[m\x1b[2m=\x1b[mc\n"
    )
    o.append("record/prefix/json.notty")
    o.append('{"level":"info","prefix":"prefix","msg":"info"}\n')
    o.append("record/prefix/logfmt.notty")
    o.append("level=info prefix=prefix msg=info\n")
    o.append("record/prefix/text.notty")
    o.append("INFO  prefix: info\n")
    o.append("record/prefix/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  \x1b[1;2mprefix:\x1b[m info\n")
    o.append("record/prefix_needs_quoting/json.notty")
    o.append('{"level":"info","prefix":"my app","msg":"m"}\n')
    o.append("record/prefix_needs_quoting/logfmt.notty")
    o.append('level=info prefix="my app" msg=m\n')
    o.append("record/prefix_needs_quoting/text.notty")
    o.append("INFO  my app: m\n")
    o.append("record/prefix_needs_quoting/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  \x1b[1;2mmy app:\x1b[m m\n")
    o.append("record/print_empty/json.notty")
    o.append("{}\n")
    o.append("record/print_empty/logfmt.notty")
    o.append("\n")
    o.append("record/print_empty/text.notty")
    o.append("\n")
    o.append("record/print_empty/text.truecolor")
    o.append("\n")
    o.append("record/print_passes_fatal_filter/json.notty")
    o.append('{"msg":"msg","k":"v"}\n{"msg":"n=3"}\n')
    o.append("record/print_passes_fatal_filter/logfmt.notty")
    o.append('msg=msg k=v\nmsg="n=3"\n')
    o.append("record/print_passes_fatal_filter/text.notty")
    o.append("msg k=v\nn=3\n")
    o.append("record/print_passes_fatal_filter/text.truecolor")
    o.append("msg \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\nn=3\n")
    o.append("record/quote_backslash/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\\\b"}\n')
    o.append("record/quote_backslash/logfmt.notty")
    o.append("level=info msg=msg key=a\\b\n")
    o.append("record/quote_backslash/text.notty")
    o.append("INFO  msg key=a\\b\n")
    o.append("record/quote_backslash/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[ma\\b\n")
    o.append("record/quote_backslash_space/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\\\ b"}\n')
    o.append("record/quote_backslash_space/logfmt.notty")
    o.append('level=info msg=msg key="a\\\\ b"\n')
    o.append("record/quote_backslash_space/text.notty")
    o.append('INFO  msg key="a\\ b"\n')
    o.append("record/quote_backslash_space/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\ b"\n')
    o.append("record/quote_backspace/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\bb"}\n')
    o.append("record/quote_backspace/logfmt.notty")
    o.append('level=info msg=msg key="a\\u0008b"\n')
    o.append("record/quote_backspace/text.notty")
    o.append('INFO  msg key="a\\bb"\n')
    o.append("record/quote_backspace/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\bb"\n')
    o.append("record/quote_bell/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u0007b"}\n')
    o.append("record/quote_bell/logfmt.notty")
    o.append('level=info msg=msg key="a\\u0007b"\n')
    o.append("record/quote_bell/text.notty")
    o.append('INFO  msg key="a\\ab"\n')
    o.append("record/quote_bell/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\ab"\n')
    o.append("record/quote_bom_feff/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a﻿b"}\n')
    o.append("record/quote_bom_feff/logfmt.notty")
    o.append("level=info msg=msg key=a﻿b\n")
    o.append("record/quote_bom_feff/text.notty")
    o.append('INFO  msg key="a\\ufeffb"\n')
    o.append("record/quote_bom_feff/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\ufeffb"\n'
    )
    o.append("record/quote_cjk/json.notty")
    o.append('{"level":"info","msg":"msg","key":"日本語"}\n')
    o.append("record/quote_cjk/logfmt.notty")
    o.append("level=info msg=msg key=日本語\n")
    o.append("record/quote_cjk/text.notty")
    o.append("INFO  msg key=日本語\n")
    o.append("record/quote_cjk/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m日本語\n")
    o.append("record/quote_combining/json.notty")
    o.append('{"level":"info","msg":"msg","key":"é"}\n')
    o.append("record/quote_combining/logfmt.notty")
    o.append("level=info msg=msg key=é\n")
    o.append("record/quote_combining/text.notty")
    o.append("INFO  msg key=é\n")
    o.append("record/quote_combining/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mé\n")
    o.append("record/quote_cr/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\rb"}\n')
    o.append("record/quote_cr/logfmt.notty")
    o.append('level=info msg=msg key="a\\rb"\n')
    o.append("record/quote_cr/text.notty")
    o.append('INFO  msg key="a\\rb"\n')
    o.append("record/quote_cr/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\rb"\n')
    o.append("record/quote_ctrl_01/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u0001b"}\n')
    o.append("record/quote_ctrl_01/logfmt.notty")
    o.append('level=info msg=msg key="a\\u0001b"\n')
    o.append("record/quote_ctrl_01/text.notty")
    o.append('INFO  msg key="a\\x01b"\n')
    o.append("record/quote_ctrl_01/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\x01b"\n')
    o.append("record/quote_ctrl_1f/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u001fb"}\n')
    o.append("record/quote_ctrl_1f/logfmt.notty")
    o.append('level=info msg=msg key="a\\u001fb"\n')
    o.append("record/quote_ctrl_1f/text.notty")
    o.append('INFO  msg key="a\\x1fb"\n')
    o.append("record/quote_ctrl_1f/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\x1fb"\n')
    o.append("record/quote_del/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\x7fb"}\n')
    o.append("record/quote_del/logfmt.notty")
    o.append('level=info msg=msg key="a\\u007fb"\n')
    o.append("record/quote_del/text.notty")
    o.append('INFO  msg key="a\\u007fb"\n')
    o.append("record/quote_del/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u007fb"\n'
    )
    o.append("record/quote_dquote/json.notty")
    o.append('{"level":"info","msg":"msg","key":"say \\"hi\\""}\n')
    o.append("record/quote_dquote/logfmt.notty")
    o.append('level=info msg=msg key="say \\"hi\\""\n')
    o.append("record/quote_dquote/text.notty")
    o.append('INFO  msg key="say \\"hi\\""\n')
    o.append("record/quote_dquote/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"say \\"hi\\""\n'
    )
    o.append("record/quote_dquote_and_tab/json.notty")
    o.append('{"level":"info","msg":"msg","key":"\\"\\t\\""}\n')
    o.append("record/quote_dquote_and_tab/logfmt.notty")
    o.append('level=info msg=msg key="\\"\\t\\""\n')
    o.append("record/quote_dquote_and_tab/text.notty")
    o.append('INFO  msg key="\\"\\t\\""\n')
    o.append("record/quote_dquote_and_tab/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"\\"\\t\\""\n'
    )
    o.append("record/quote_dquote_only/json.notty")
    o.append('{"level":"info","msg":"msg","key":"\\""}\n')
    o.append("record/quote_dquote_only/logfmt.notty")
    o.append('level=info msg=msg key="\\""\n')
    o.append("record/quote_dquote_only/text.notty")
    o.append('INFO  msg key="\\""\n')
    o.append("record/quote_dquote_only/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"\\""\n')
    o.append("record/quote_em_space/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a b"}\n')
    o.append("record/quote_em_space/logfmt.notty")
    o.append("level=info msg=msg key=a b\n")
    o.append("record/quote_em_space/text.notty")
    o.append('INFO  msg key="a\\u2003b"\n')
    o.append("record/quote_em_space/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u2003b"\n'
    )
    o.append("record/quote_emoji/json.notty")
    o.append('{"level":"info","msg":"msg","key":"👍🐱"}\n')
    o.append("record/quote_emoji/logfmt.notty")
    o.append("level=info msg=msg key=👍🐱\n")
    o.append("record/quote_emoji/text.notty")
    o.append("INFO  msg key=👍🐱\n")
    o.append("record/quote_emoji/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m👍🐱\n")
    o.append("record/quote_emoji_zwj/json.notty")
    o.append('{"level":"info","msg":"msg","key":"👩‍💻"}\n')
    o.append("record/quote_emoji_zwj/logfmt.notty")
    o.append("level=info msg=msg key=👩‍💻\n")
    o.append("record/quote_emoji_zwj/text.notty")
    o.append('INFO  msg key="👩\\u200d💻"\n')
    o.append("record/quote_emoji_zwj/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"👩\\u200d💻"\n'
    )
    o.append("record/quote_equals/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a=b"}\n')
    o.append("record/quote_equals/logfmt.notty")
    o.append('level=info msg=msg key="a=b"\n')
    o.append("record/quote_equals/text.notty")
    o.append('INFO  msg key="a=b"\n')
    o.append("record/quote_equals/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a=b"\n')
    o.append("record/quote_esc_raw_ansi/json.notty")
    o.append('{"level":"info","msg":"msg","key":"\\u001b[31mred\\u001b[0m"}\n')
    o.append("record/quote_esc_raw_ansi/logfmt.notty")
    o.append('level=info msg=msg key="\\u001b[31mred\\u001b[0m"\n')
    o.append("record/quote_esc_raw_ansi/text.notty")
    o.append('INFO  msg key="\\x1b[31mred\\x1b[0m"\n')
    o.append("record/quote_esc_raw_ansi/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg"
        ' \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"\\x1b[31mred\\x1b[0m"\n'
    )
    o.append("record/quote_ff/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\fb"}\n')
    o.append("record/quote_ff/logfmt.notty")
    o.append('level=info msg=msg key="a\\u000cb"\n')
    o.append("record/quote_ff/text.notty")
    o.append('INFO  msg key="a\\fb"\n')
    o.append("record/quote_ff/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\fb"\n')
    o.append("record/quote_html/json.notty")
    o.append('{"level":"info","msg":"msg","key":"<a&b>"}\n')
    o.append("record/quote_html/logfmt.notty")
    o.append("level=info msg=msg key=<a&b>\n")
    o.append("record/quote_html/text.notty")
    o.append("INFO  msg key=<a&b>\n")
    o.append("record/quote_html/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m<a&b>\n")
    o.append("record/quote_invalid_utf8/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a�b"}\n')
    o.append("record/quote_invalid_utf8/logfmt.notty")
    o.append('level=info msg=msg key="a\\ufffdb"\n')
    o.append("record/quote_invalid_utf8/text.notty")
    o.append('INFO  msg key="ab"\n')
    o.append("record/quote_invalid_utf8_truncated/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a��"}\n')
    o.append("record/quote_invalid_utf8_truncated/logfmt.notty")
    o.append('level=info msg=msg key="a\\ufffd\\ufffd"\n')
    o.append("record/quote_invalid_utf8_with_tab/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a�\\tb"}\n')
    o.append("record/quote_invalid_utf8_with_tab/logfmt.notty")
    o.append('level=info msg=msg key="a\\ufffd\\tb"\n')
    o.append("record/quote_invalid_utf8_with_tab/text.notty")
    o.append('INFO  msg key="a�\\tb"\n')
    o.append("record/quote_invalid_utf8_with_tab/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a�\\tb"\n')
    o.append("record/quote_leading_space/json.notty")
    o.append('{"level":"info","msg":"msg","key":" a"}\n')
    o.append("record/quote_leading_space/logfmt.notty")
    o.append('level=info msg=msg key=" a"\n')
    o.append("record/quote_leading_space/text.notty")
    o.append('INFO  msg key=" a"\n')
    o.append("record/quote_leading_space/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m" a"\n')
    o.append("record/quote_line_separator/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u2028b"}\n')
    o.append("record/quote_line_separator/logfmt.notty")
    o.append("level=info msg=msg key=a b\n")
    o.append("record/quote_line_separator/text.notty")
    o.append('INFO  msg key="a\\u2028b"\n')
    o.append("record/quote_line_separator/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u2028b"\n'
    )
    o.append("record/quote_nbsp/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a b"}\n')
    o.append("record/quote_nbsp/logfmt.notty")
    o.append("level=info msg=msg key=a b\n")
    o.append("record/quote_nbsp/text.notty")
    o.append('INFO  msg key="a\\u00a0b"\n')
    o.append("record/quote_nbsp/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u00a0b"\n'
    )
    o.append("record/quote_nel_0085/json.notty")
    o.append('{"level":"info","msg":"msg","key":"ab"}\n')
    o.append("record/quote_nel_0085/logfmt.notty")
    o.append("level=info msg=msg key=ab\n")
    o.append("record/quote_nel_0085/text.notty")
    o.append('INFO  msg key="a\\u0085b"\n')
    o.append("record/quote_nel_0085/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u0085b"\n'
    )
    o.append("record/quote_nul/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u0000b"}\n')
    o.append("record/quote_nul/logfmt.notty")
    o.append('level=info msg=msg key="a\\u0000b"\n')
    o.append("record/quote_nul/text.notty")
    o.append('INFO  msg key="a\\x00b"\n')
    o.append("record/quote_nul/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\x00b"\n')
    o.append("record/quote_paragraph_separator/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u2029b"}\n')
    o.append("record/quote_paragraph_separator/logfmt.notty")
    o.append("level=info msg=msg key=a b\n")
    o.append("record/quote_paragraph_separator/text.notty")
    o.append('INFO  msg key="a\\u2029b"\n')
    o.append("record/quote_paragraph_separator/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u2029b"\n'
    )
    o.append("record/quote_plain_ascii/json.notty")
    o.append('{"level":"info","msg":"msg","key":"abc-_.:/123"}\n')
    o.append("record/quote_plain_ascii/logfmt.notty")
    o.append("level=info msg=msg key=abc-_.:/123\n")
    o.append("record/quote_plain_ascii/text.notty")
    o.append("INFO  msg key=abc-_.:/123\n")
    o.append("record/quote_plain_ascii/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mabc-_.:/123\n"
    )
    o.append("record/quote_private_use_e000/json.notty")
    o.append('{"level":"info","msg":"msg","key":"ab"}\n')
    o.append("record/quote_private_use_e000/logfmt.notty")
    o.append("level=info msg=msg key=ab\n")
    o.append("record/quote_private_use_e000/text.notty")
    o.append('INFO  msg key="a\\ue000b"\n')
    o.append("record/quote_private_use_e000/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\ue000b"\n'
    )
    o.append("record/quote_private_use_f0000/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a󰀀b"}\n')
    o.append("record/quote_private_use_f0000/logfmt.notty")
    o.append("level=info msg=msg key=a󰀀b\n")
    o.append("record/quote_private_use_f0000/text.notty")
    o.append('INFO  msg key="a\\U000f0000b"\n')
    o.append("record/quote_private_use_f0000/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\U000f0000b"\n'
    )
    o.append("record/quote_space/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a b"}\n')
    o.append("record/quote_space/logfmt.notty")
    o.append('level=info msg=msg key="a b"\n')
    o.append("record/quote_space/text.notty")
    o.append('INFO  msg key="a b"\n')
    o.append("record/quote_space/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a b"\n')
    o.append("record/quote_tab/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\tb"}\n')
    o.append("record/quote_tab/logfmt.notty")
    o.append('level=info msg=msg key="a\\tb"\n')
    o.append("record/quote_tab/text.notty")
    o.append('INFO  msg key="a\\tb"\n')
    o.append("record/quote_tab/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\tb"\n')
    o.append("record/quote_unicode_letters/json.notty")
    o.append('{"level":"info","msg":"msg","key":"ключ"}\n')
    o.append("record/quote_unicode_letters/logfmt.notty")
    o.append("level=info msg=msg key=ключ\n")
    o.append("record/quote_unicode_letters/text.notty")
    o.append("INFO  msg key=ключ\n")
    o.append("record/quote_unicode_letters/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mключ\n")
    o.append("record/quote_vt/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a\\u000bb"}\n')
    o.append("record/quote_vt/logfmt.notty")
    o.append('level=info msg=msg key="a\\u000bb"\n')
    o.append("record/quote_vt/text.notty")
    o.append('INFO  msg key="a\\vb"\n')
    o.append("record/quote_vt/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\vb"\n')
    o.append("record/quote_zwsp_200b/json.notty")
    o.append('{"level":"info","msg":"msg","key":"a​b"}\n')
    o.append("record/quote_zwsp_200b/logfmt.notty")
    o.append("level=info msg=msg key=a​b\n")
    o.append("record/quote_zwsp_200b/text.notty")
    o.append('INFO  msg key="a\\u200bb"\n')
    o.append("record/quote_zwsp_200b/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"a\\u200bb"\n'
    )
    o.append("record/reserved_key_caller_prefix/json.notty")
    o.append(
        '{"level":"info","msg":"m","caller":"c.go:9","prefix":"p"}\n{"level":"info","msg":"m"}\n'
    )
    o.append("record/reserved_key_caller_prefix/logfmt.notty")
    o.append(
        "level=info msg=m caller=c.go:9 prefix=p\nlevel=info msg=m caller=7 prefix=8\n"
    )
    o.append("record/reserved_key_caller_prefix/text.notty")
    o.append("INFO  m <c.go:9> p:\nINFO  m\n")
    o.append("record/reserved_key_caller_prefix/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2m<c.go:9>\x1b[m"
        " \x1b[1;2mp:\x1b[m\n\x1b[1;38;5;86mINFO\x1b[m  m\n"
    )
    o.append("record/reserved_key_level_string/json.notty")
    o.append('{"level":"info","msg":"m"}\n')
    o.append("record/reserved_key_level_string/logfmt.notty")
    o.append("level=info msg=m level=x\n")
    o.append("record/reserved_key_level_string/text.notty")
    o.append("INFO  m\n")
    o.append("record/reserved_key_level_string/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m\n")
    o.append("record/reserved_key_level_value/json.notty")
    o.append('{"level":"info","msg":"m","level":"error"}\n')
    o.append("record/reserved_key_level_value/logfmt.notty")
    o.append("level=info msg=m level=error\n")
    o.append("record/reserved_key_level_value/text.notty")
    o.append("INFO  m ERROR\n")
    o.append("record/reserved_key_level_value/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[1;38;5;204mERROR\x1b[m\n")
    o.append("record/reserved_key_msg/json.notty")
    o.append('{"level":"info","msg":"m","msg":"x"}\n')
    o.append("record/reserved_key_msg/logfmt.notty")
    o.append("level=info msg=m msg=x\n")
    o.append("record/reserved_key_msg/text.notty")
    o.append("INFO  m x\n")
    o.append("record/reserved_key_msg/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m x\n")
    o.append("record/reserved_key_time/json.notty")
    o.append(
        '{"level":"info","msg":"m"}\n{"level":"info","msg":"m","time":"2023/09/14'
        ' 13:45:30"}\n'
    )
    o.append("record/reserved_key_time/logfmt.notty")
    o.append('level=info msg=m time=x\nlevel=info msg=m time="2023/09/14 13:45:30"\n')
    o.append("record/reserved_key_time/text.notty")
    o.append("INFO  m\nINFO  m 2023/09/14 13:45:30\n")
    o.append("record/reserved_key_time/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n\x1b[1;38;5;86mINFO\x1b[m  m 2023/09/14"
        " 13:45:30\n"
    )
    o.append("record/slog_attr_top_level/json.notty")
    o.append('{"level":"info","msg":"m","a":"b","n":1}\n')
    o.append("record/slog_attr_top_level/logfmt.notty")
    o.append('level=info msg=m ab="n=1"\n')
    o.append("record/slog_attr_top_level/text.notty")
    o.append('INFO  m a=b="n=1"\n')
    o.append("record/slog_attr_top_level/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2ma=b\x1b[m\x1b[2m=\x1b[m"n=1"\n')
    o.append("record/slog_empty_group_then_field/json.notty")
    o.append('{"level":"info","msg":"m","g":{}"after":2}\n')
    o.append("record/slog_empty_group_then_field/logfmt.notty")
    o.append("level=info msg=m g=[] after=2\n")
    o.append("record/slog_empty_group_then_field/text.notty")
    o.append("INFO  m g=[] after=2\n")
    o.append("record/slog_empty_group_then_field/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mg\x1b[m\x1b[2m=\x1b[m[]"
        " \x1b[2mafter\x1b[m\x1b[2m=\x1b[m2\n"
    )
    o.append("record/slog_group_top_level/json.notty")
    o.append('{"level":"info","msg":"m","g":{"b":true},"k":"v"}\n')
    o.append("record/slog_group_top_level/logfmt.notty")
    o.append('level=info msg=m g[btrue]=k v="missing value"\n')
    o.append("record/slog_group_top_level/text.notty")
    o.append('INFO  m g=[b=true]=k v="missing value"\n')
    o.append("record/slog_group_top_level/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mg=[b=true]\x1b[m\x1b[2m=\x1b[mk"
        ' \x1b[2mv\x1b[m\x1b[2m=\x1b[m"missing value"\n'
    )
    o.append("record/slog_nested_group_then_field/json.notty")
    o.append('{"level":"info","msg":"m","g":{"h":{"x":1}},"after":2}\n')
    o.append("record/slog_nested_group_then_field/logfmt.notty")
    o.append('level=info msg=m g="[h=[x=1]]" after=2\n')
    o.append("record/slog_nested_group_then_field/text.notty")
    o.append('INFO  m g="[h=[x=1]]" after=2\n')
    o.append("record/slog_nested_group_then_field/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mg\x1b[m\x1b[2m=\x1b[m"[h=[x=1]]"'
        " \x1b[2mafter\x1b[m\x1b[2m=\x1b[m2\n"
    )
    o.append("record/timestamp_default_format/json.notty")
    o.append('{"time":"2023/09/14 13:45:30","level":"info","msg":"info"}\n')
    o.append("record/timestamp_default_format/logfmt.notty")
    o.append('time="2023/09/14 13:45:30" level=info msg=info\n')
    o.append("record/timestamp_default_format/text.notty")
    o.append("2023/09/14 13:45:30 INFO  info\n")
    o.append("record/timestamp_default_format/text.truecolor")
    o.append("2023/09/14 13:45:30 \x1b[1;38;5;86mINFO\x1b[m  info\n")
    o.append("record/timestamp_kitchen/json.notty")
    o.append('{"time":"12:00AM","level":"error","msg":"error","foo":"missing value"}\n')
    o.append("record/timestamp_kitchen/logfmt.notty")
    o.append('time=12:00AM level=error msg=error foo="missing value"\n')
    o.append("record/timestamp_kitchen/text.notty")
    o.append('12:00AM ERROR error foo="missing value"\n')
    o.append("record/timestamp_kitchen/text.truecolor")
    o.append(
        "12:00AM \x1b[1;38;5;204mERROR\x1b[m error"
        ' \x1b[2mfoo\x1b[m\x1b[2m=\x1b[m"missing value"\n'
    )
    o.append("record/timestamp_rfc3339nano/json.notty")
    o.append('{"time":"2023-09-14T13:45:30.123456789Z","level":"info","msg":"m"}\n')
    o.append("record/timestamp_rfc3339nano/logfmt.notty")
    o.append("time=2023-09-14T13:45:30.123456789Z level=info msg=m\n")
    o.append("record/timestamp_rfc3339nano/text.notty")
    o.append("2023-09-14T13:45:30.123456789Z INFO  m\n")
    o.append("record/timestamp_rfc3339nano/text.truecolor")
    o.append("2023-09-14T13:45:30.123456789Z \x1b[1;38;5;86mINFO\x1b[m  m\n")
    o.append("record/timestamp_utc_conversion/json.notty")
    o.append('{"time":"2023/09/14 08:15:30","level":"info","msg":"m"}\n')
    o.append("record/timestamp_utc_conversion/logfmt.notty")
    o.append('time="2023/09/14 08:15:30" level=info msg=m\n')
    o.append("record/timestamp_utc_conversion/text.notty")
    o.append("2023/09/14 08:15:30 INFO  m\n")
    o.append("record/timestamp_utc_conversion/text.truecolor")
    o.append("2023/09/14 08:15:30 \x1b[1;38;5;86mINFO\x1b[m  m\n")
    o.append("record/timestamp_year2/json.notty")
    o.append('{"time":"0002/01/01 00:00:00","level":"info","msg":"info"}\n')
    o.append("record/timestamp_year2/logfmt.notty")
    o.append('time="0002/01/01 00:00:00" level=info msg=info\n')
    o.append("record/timestamp_year2/text.notty")
    o.append("0002/01/01 00:00:00 INFO  info\n")
    o.append("record/timestamp_year2/text.truecolor")
    o.append("0002/01/01 00:00:00 \x1b[1;38;5;86mINFO\x1b[m  info\n")
    o.append("record/timestamp_zero_omitted/json.notty")
    o.append('{"level":"info","msg":"m"}\n')
    o.append("record/timestamp_zero_omitted/logfmt.notty")
    o.append("level=info msg=m\n")
    o.append("record/timestamp_zero_omitted/text.notty")
    o.append("INFO  m\n")
    o.append("record/timestamp_zero_omitted/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m\n")
    o.append("record/value_bool_false/json.notty")
    o.append('{"level":"info","msg":"msg","key":false}\n')
    o.append("record/value_bool_false/logfmt.notty")
    o.append("level=info msg=msg key=false\n")
    o.append("record/value_bool_false/text.notty")
    o.append("INFO  msg key=false\n")
    o.append("record/value_bool_false/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mfalse\n")
    o.append("record/value_bool_true/json.notty")
    o.append('{"level":"info","msg":"msg","key":true}\n')
    o.append("record/value_bool_true/logfmt.notty")
    o.append("level=info msg=msg key=true\n")
    o.append("record/value_bool_true/text.notty")
    o.append("INFO  msg key=true\n")
    o.append("record/value_bool_true/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mtrue\n")
    o.append("record/value_bytes/json.notty")
    o.append('{"level":"info","msg":"msg","key":"AAE="}\n')
    o.append("record/value_bytes/logfmt.notty")
    o.append('level=info msg=msg key="\\u0000\\u0001"\n')
    o.append("record/value_bytes/text.notty")
    o.append('INFO  msg key="[0 1]"\n')
    o.append("record/value_bytes/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"[0 1]"\n')
    o.append("record/value_bytes_text/json.notty")
    o.append('{"level":"info","msg":"msg","key":"aGk="}\n')
    o.append("record/value_bytes_text/logfmt.notty")
    o.append("level=info msg=msg key=hi\n")
    o.append("record/value_bytes_text/text.notty")
    o.append('INFO  msg key="[104 105]"\n')
    o.append("record/value_bytes_text/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"[104 105]"\n'
    )
    o.append("record/value_chan/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_duration/json.notty")
    o.append('{"level":"info","msg":"msg","key":"3h0m0s"}\n')
    o.append("record/value_duration/logfmt.notty")
    o.append("level=info msg=msg key=3h0m0s\n")
    o.append("record/value_duration/text.notty")
    o.append("INFO  msg key=3h0m0s\n")
    o.append("record/value_duration/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m3h0m0s\n")
    o.append("record/value_duration_fraction/json.notty")
    o.append('{"level":"info","msg":"msg","key":"1.5s"}\n')
    o.append("record/value_duration_fraction/logfmt.notty")
    o.append("level=info msg=msg key=1.5s\n")
    o.append("record/value_duration_fraction/text.notty")
    o.append("INFO  msg key=1.5s\n")
    o.append("record/value_duration_fraction/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m1.5s\n")
    o.append("record/value_empty_string/json.notty")
    o.append('{"level":"info","msg":"msg","key":""}\n')
    o.append("record/value_empty_string/logfmt.notty")
    o.append("level=info msg=msg key=\n")
    o.append("record/value_empty_string/text.notty")
    o.append('INFO  msg key=""\n')
    o.append("record/value_empty_string/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m""\n')
    o.append("record/value_error/json.notty")
    o.append('{"level":"info","msg":"msg","key":"error value"}\n')
    o.append("record/value_error/logfmt.notty")
    o.append('level=info msg=msg key="error value"\n')
    o.append("record/value_error/text.notty")
    o.append('INFO  msg key="error value"\n')
    o.append("record/value_error/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"error value"\n'
    )
    o.append("record/value_error_with_json_hook/json.notty")
    o.append('{"level":"info","msg":"msg","key":"error message"}\n')
    o.append("record/value_error_with_json_hook/logfmt.notty")
    o.append('level=info msg=msg key="error message"\n')
    o.append("record/value_error_with_json_hook/text.notty")
    o.append('INFO  msg key="error message"\n')
    o.append("record/value_error_with_json_hook/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"error message"\n'
    )
    o.append("record/value_error_wrapped/json.notty")
    o.append('{"level":"info","msg":"msg","key":"foo: bar"}\n')
    o.append("record/value_error_wrapped/logfmt.notty")
    o.append('level=info msg=msg key="foo: bar"\n')
    o.append("record/value_error_wrapped/text.notty")
    o.append('INFO  msg key="foo: bar"\n')
    o.append("record/value_error_wrapped/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"foo: bar"\n'
    )
    o.append("record/value_float32/json.notty")
    o.append('{"level":"info","msg":"msg","key":0.1}\n')
    o.append("record/value_float32/logfmt.notty")
    o.append("level=info msg=msg key=0.1\n")
    o.append("record/value_float32/text.notty")
    o.append("INFO  msg key=0.1\n")
    o.append("record/value_float32/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m0.1\n")
    o.append("record/value_float_0_1/json.notty")
    o.append('{"level":"info","msg":"msg","key":0.1}\n')
    o.append("record/value_float_0_1/logfmt.notty")
    o.append("level=info msg=msg key=0.1\n")
    o.append("record/value_float_0_1/text.notty")
    o.append("INFO  msg key=0.1\n")
    o.append("record/value_float_0_1/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m0.1\n")
    o.append("record/value_float_0_5/json.notty")
    o.append('{"level":"info","msg":"msg","key":0.5}\n')
    o.append("record/value_float_0_5/logfmt.notty")
    o.append("level=info msg=msg key=0.5\n")
    o.append("record/value_float_0_5/text.notty")
    o.append("INFO  msg key=0.5\n")
    o.append("record/value_float_0_5/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m0.5\n")
    o.append("record/value_float_123/json.notty")
    o.append('{"level":"info","msg":"msg","key":123}\n')
    o.append("record/value_float_123/logfmt.notty")
    o.append("level=info msg=msg key=123\n")
    o.append("record/value_float_123/text.notty")
    o.append("INFO  msg key=123\n")
    o.append("record/value_float_123/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m123\n")
    o.append("record/value_float_1e-7/json.notty")
    o.append('{"level":"info","msg":"msg","key":1e-7}\n')
    o.append("record/value_float_1e-7/logfmt.notty")
    o.append("level=info msg=msg key=1e-07\n")
    o.append("record/value_float_1e-7/text.notty")
    o.append("INFO  msg key=1e-07\n")
    o.append("record/value_float_1e-7/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m1e-07\n")
    o.append("record/value_float_1e20/json.notty")
    o.append('{"level":"info","msg":"msg","key":100000000000000000000}\n')
    o.append("record/value_float_1e20/logfmt.notty")
    o.append("level=info msg=msg key=1e+20\n")
    o.append("record/value_float_1e20/text.notty")
    o.append("INFO  msg key=1e+20\n")
    o.append("record/value_float_1e20/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m1e+20\n")
    o.append("record/value_float_1e21/json.notty")
    o.append('{"level":"info","msg":"msg","key":1e+21}\n')
    o.append("record/value_float_1e21/logfmt.notty")
    o.append("level=info msg=msg key=1e+21\n")
    o.append("record/value_float_1e21/text.notty")
    o.append("INFO  msg key=1e+21\n")
    o.append("record/value_float_1e21/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m1e+21\n")
    o.append("record/value_float_1e6/json.notty")
    o.append('{"level":"info","msg":"msg","key":1000000}\n')
    o.append("record/value_float_1e6/logfmt.notty")
    o.append("level=info msg=msg key=1e+06\n")
    o.append("record/value_float_1e6/text.notty")
    o.append("INFO  msg key=1e+06\n")
    o.append("record/value_float_1e6/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m1e+06\n")
    o.append("record/value_float_inf/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_float_inf/logfmt.notty")
    o.append("level=info msg=msg key=+Inf\n")
    o.append("record/value_float_inf/text.notty")
    o.append("INFO  msg key=+Inf\n")
    o.append("record/value_float_inf/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m+Inf\n")
    o.append("record/value_float_nan/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_float_nan/logfmt.notty")
    o.append("level=info msg=msg key=NaN\n")
    o.append("record/value_float_nan/text.notty")
    o.append("INFO  msg key=NaN\n")
    o.append("record/value_float_nan/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mNaN\n")
    o.append("record/value_float_neg_inf/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_float_neg_inf/logfmt.notty")
    o.append("level=info msg=msg key=-Inf\n")
    o.append("record/value_float_neg_inf/text.notty")
    o.append("INFO  msg key=-Inf\n")
    o.append("record/value_float_neg_inf/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m-Inf\n")
    o.append("record/value_float_neg_zero/json.notty")
    o.append('{"level":"info","msg":"msg","key":-0}\n')
    o.append("record/value_float_neg_zero/logfmt.notty")
    o.append("level=info msg=msg key=-0\n")
    o.append("record/value_float_neg_zero/text.notty")
    o.append("INFO  msg key=-0\n")
    o.append("record/value_float_neg_zero/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m-0\n")
    o.append("record/value_func/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_int/json.notty")
    o.append('{"level":"info","msg":"msg","key":42}\n')
    o.append("record/value_int/logfmt.notty")
    o.append("level=info msg=msg key=42\n")
    o.append("record/value_int/text.notty")
    o.append("INFO  msg key=42\n")
    o.append("record/value_int/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m42\n")
    o.append("record/value_int64_min/json.notty")
    o.append('{"level":"info","msg":"msg","key":-9223372036854775808}\n')
    o.append("record/value_int64_min/logfmt.notty")
    o.append("level=info msg=msg key=-9223372036854775808\n")
    o.append("record/value_int64_min/text.notty")
    o.append("INFO  msg key=-9223372036854775808\n")
    o.append("record/value_int64_min/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg"
        " \x1b[2mkey\x1b[m\x1b[2m=\x1b[m-9223372036854775808\n"
    )
    o.append("record/value_int_negative/json.notty")
    o.append('{"level":"info","msg":"msg","key":-7}\n')
    o.append("record/value_int_negative/logfmt.notty")
    o.append("level=info msg=msg key=-7\n")
    o.append("record/value_int_negative/text.notty")
    o.append("INFO  msg key=-7\n")
    o.append("record/value_int_negative/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m-7\n")
    o.append("record/value_json_marshaler/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"custom":true}}\n')
    o.append("record/value_json_marshaler/logfmt.notty")
    o.append("level=info msg=msg key={A:1}\n")
    o.append("record/value_json_marshaler/text.notty")
    o.append("INFO  msg key={A:1}\n")
    o.append("record/value_json_marshaler/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m{A:1}\n")
    o.append("record/value_json_marshaler_fails/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_log_valuer_group/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"first":"hello","last":"world"}}\n')
    o.append("record/value_log_valuer_int/json.notty")
    o.append('{"level":"info","msg":"msg","key":42}\n')
    o.append("record/value_log_valuer_int/logfmt.notty")
    o.append('level=info msg=msg key="{v:{_:[] num:42 any:4}}"\n')
    o.append("record/value_log_valuer_int/text.notty")
    o.append('INFO  msg key="{v:{_:[] num:42 any:4}}"\n')
    o.append("record/value_log_valuer_int/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"{v:{_:[] num:42'
        ' any:4}}"\n'
    )
    o.append("record/value_map_int_keys/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"1":"a","10":"j","2":"b"}}\n')
    o.append("record/value_map_int_keys/logfmt.notty")
    o.append('level=info msg=msg key="map[1:a 2:b 10:j]"\n')
    o.append("record/value_map_int_keys/text.notty")
    o.append('INFO  msg key="map[1:a 2:b 10:j]"\n')
    o.append("record/value_map_int_keys/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"map[1:a 2:b'
        ' 10:j]"\n'
    )
    o.append("record/value_map_nested/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"a":{"b":123}}}\n')
    o.append("record/value_map_nested/logfmt.notty")
    o.append("level=info msg=msg key=map[a:map[b:123]]\n")
    o.append("record/value_map_nested/text.notty")
    o.append("INFO  msg key=map[a:map[b:123]]\n")
    o.append("record/value_map_nested/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg"
        " \x1b[2mkey\x1b[m\x1b[2m=\x1b[mmap[a:map[b:123]]\n"
    )
    o.append("record/value_map_one/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"bar":"baz"}}\n')
    o.append("record/value_map_one/logfmt.notty")
    o.append("level=info msg=msg key=map[bar:baz]\n")
    o.append("record/value_map_one/text.notty")
    o.append("INFO  msg key=map[bar:baz]\n")
    o.append("record/value_map_one/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mmap[bar:baz]\n"
    )
    o.append("record/value_map_sorted/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"baz":"qux","foo":"bar"}}\n')
    o.append("record/value_map_sorted/logfmt.notty")
    o.append('level=info msg=msg key="map[baz:qux foo:bar]"\n')
    o.append("record/value_map_sorted/text.notty")
    o.append('INFO  msg key="map[baz:qux foo:bar]"\n')
    o.append("record/value_map_sorted/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"map[baz:qux'
        ' foo:bar]"\n'
    )
    o.append("record/value_map_struct_keys/json.notty")
    o.append('{"level":"info","msg":"msg","key":"invalid value"}\n')
    o.append("record/value_nil/json.notty")
    o.append('{"level":"info","msg":"msg","key":null}\n')
    o.append("record/value_nil/logfmt.notty")
    o.append("level=info msg=msg key=null\n")
    o.append("record/value_nil/text.notty")
    o.append("INFO  msg key=<nil>\n")
    o.append("record/value_nil/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m<nil>\n")
    o.append("record/value_pointer_pointer/json.notty")
    o.append('{"level":"info","msg":"msg","key":"pointer"}\n')
    o.append("record/value_slice_empty/json.notty")
    o.append('{"level":"info","msg":"msg","key":[]}\n')
    o.append("record/value_slice_empty/logfmt.notty")
    o.append("level=info msg=msg key=[]\n")
    o.append("record/value_slice_empty/text.notty")
    o.append("INFO  msg key=[]\n")
    o.append("record/value_slice_empty/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m[]\n")
    o.append("record/value_slice_errors/json.notty")
    o.append('{"level":"info","msg":"msg","key":[{},{}]}\n')
    o.append("record/value_slice_errors/logfmt.notty")
    o.append('level=info msg=msg key="[error1 error2]"\n')
    o.append("record/value_slice_errors/text.notty")
    o.append('INFO  msg key="[error1 error2]"\n')
    o.append("record/value_slice_errors/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"[error1'
        ' error2]"\n'
    )
    o.append("record/value_slice_ints/json.notty")
    o.append('{"level":"info","msg":"msg","key":[1,2,3]}\n')
    o.append("record/value_slice_ints/logfmt.notty")
    o.append('level=info msg=msg key="[1 2 3]"\n')
    o.append("record/value_slice_ints/text.notty")
    o.append('INFO  msg key="[1 2 3]"\n')
    o.append("record/value_slice_ints/text.truecolor")
    o.append('\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"[1 2 3]"\n')
    o.append("record/value_slice_strings/json.notty")
    o.append('{"level":"info","msg":"msg","key":["foo","bar"]}\n')
    o.append("record/value_slice_strings/logfmt.notty")
    o.append('level=info msg=msg key="[foo bar]"\n')
    o.append("record/value_slice_strings/text.notty")
    o.append('INFO  msg key="[foo bar]"\n')
    o.append("record/value_slice_strings/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"[foo bar]"\n'
    )
    o.append("record/value_slog_any/json.notty")
    o.append('{"level":"info","msg":"msg","key":42}\n')
    o.append("record/value_slog_any/logfmt.notty")
    o.append("level=info msg=msg key=42\n")
    o.append("record/value_slog_any/text.notty")
    o.append("INFO  msg key=42\n")
    o.append("record/value_slog_any/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m42\n")
    o.append("record/value_slog_bool/json.notty")
    o.append('{"level":"info","msg":"msg","key":false}\n')
    o.append("record/value_slog_bool/logfmt.notty")
    o.append("level=info msg=msg key=false\n")
    o.append("record/value_slog_bool/text.notty")
    o.append("INFO  msg key=false\n")
    o.append("record/value_slog_bool/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mfalse\n")
    o.append("record/value_slog_duration/json.notty")
    o.append('{"level":"info","msg":"msg","key":10800000000000}\n')
    o.append("record/value_slog_duration/logfmt.notty")
    o.append("level=info msg=msg key=3h0m0s\n")
    o.append("record/value_slog_duration/text.notty")
    o.append("INFO  msg key=3h0m0s\n")
    o.append("record/value_slog_duration/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m3h0m0s\n")
    o.append("record/value_slog_error/json.notty")
    o.append('{"level":"info","msg":"msg","key":"error message"}\n')
    o.append("record/value_slog_error/logfmt.notty")
    o.append('level=info msg=msg key="error message"\n')
    o.append("record/value_slog_error/text.notty")
    o.append('INFO  msg key="error message"\n')
    o.append("record/value_slog_error/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"error message"\n'
    )
    o.append("record/value_slog_error_with_json_hook/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"json":"hook"}}\n')
    o.append("record/value_slog_error_with_json_hook/logfmt.notty")
    o.append('level=info msg=msg key="error message"\n')
    o.append("record/value_slog_error_with_json_hook/text.notty")
    o.append('INFO  msg key="error message"\n')
    o.append("record/value_slog_error_with_json_hook/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"error message"\n'
    )
    o.append("record/value_slog_float64/json.notty")
    o.append('{"level":"info","msg":"msg","key":123}\n')
    o.append("record/value_slog_float64/logfmt.notty")
    o.append("level=info msg=msg key=123\n")
    o.append("record/value_slog_float64/text.notty")
    o.append("INFO  msg key=123\n")
    o.append("record/value_slog_float64/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m123\n")
    o.append("record/value_slog_group_empty/json.notty")
    o.append('{"level":"info","msg":"msg","key":{}}\n')
    o.append("record/value_slog_group_empty/logfmt.notty")
    o.append("level=info msg=msg key=[]\n")
    o.append("record/value_slog_group_empty/text.notty")
    o.append("INFO  msg key=[]\n")
    o.append("record/value_slog_group_empty/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m[]\n")
    o.append("record/value_slog_group_value/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"b":true,"n":1}}\n')
    o.append("record/value_slog_group_value/logfmt.notty")
    o.append('level=info msg=msg key="[b=true n=1]"\n')
    o.append("record/value_slog_group_value/text.notty")
    o.append('INFO  msg key="[b=true n=1]"\n')
    o.append("record/value_slog_group_value/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"[b=true n=1]"\n'
    )
    o.append("record/value_slog_string/json.notty")
    o.append('{"level":"info","msg":"msg","key":"hello"}\n')
    o.append("record/value_slog_string/logfmt.notty")
    o.append("level=info msg=msg key=hello\n")
    o.append("record/value_slog_string/text.notty")
    o.append("INFO  msg key=hello\n")
    o.append("record/value_slog_string/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mhello\n")
    o.append("record/value_slog_time/json.notty")
    o.append('{"level":"info","msg":"msg","key":"1970-01-01T00:00:00Z"}\n')
    o.append("record/value_slog_time/logfmt.notty")
    o.append('level=info msg=msg key="1970-01-01 00:00:00 +0000 UTC"\n')
    o.append("record/value_slog_time/text.notty")
    o.append('INFO  msg key="1970-01-01 00:00:00 +0000 UTC"\n')
    o.append("record/value_slog_time/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"1970-01-01'
        ' 00:00:00 +0000 UTC"\n'
    )
    o.append("record/value_slog_uint64/json.notty")
    o.append('{"level":"info","msg":"msg","key":42}\n')
    o.append("record/value_slog_uint64/logfmt.notty")
    o.append("level=info msg=msg key=42\n")
    o.append("record/value_slog_uint64/text.notty")
    o.append("INFO  msg key=42\n")
    o.append("record/value_slog_uint64/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m42\n")
    o.append("record/value_string/json.notty")
    o.append('{"level":"info","msg":"msg","key":"hello"}\n')
    o.append("record/value_string/logfmt.notty")
    o.append("level=info msg=msg key=hello\n")
    o.append("record/value_string/text.notty")
    o.append("INFO  msg key=hello\n")
    o.append("record/value_string/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mhello\n")
    o.append("record/value_string_space/json.notty")
    o.append('{"level":"info","msg":"msg","key":"hello world"}\n')
    o.append("record/value_string_space/logfmt.notty")
    o.append('level=info msg=msg key="hello world"\n')
    o.append("record/value_string_space/text.notty")
    o.append('INFO  msg key="hello world"\n')
    o.append("record/value_string_space/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"hello world"\n'
    )
    o.append("record/value_stringer/json.notty")
    o.append('{"level":"info","msg":"msg","key":"stringer:x"}\n')
    o.append("record/value_stringer/logfmt.notty")
    o.append("level=info msg=msg key=stringer:x\n")
    o.append("record/value_stringer/text.notty")
    o.append("INFO  msg key=stringer:x\n")
    o.append("record/value_stringer/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[mstringer:x\n"
    )
    o.append("record/value_struct_exported/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"bar":"baz"}}\n')
    o.append("record/value_struct_exported/logfmt.notty")
    o.append("level=info msg=msg key={Bar:baz}\n")
    o.append("record/value_struct_exported/text.notty")
    o.append("INFO  msg key={Bar:baz}\n")
    o.append("record/value_struct_exported/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m{Bar:baz}\n")
    o.append("record/value_struct_nested/json.notty")
    o.append('{"level":"info","msg":"msg","key":{"Name":"n","Inner":{"A":1,"B":2}}}\n')
    o.append("record/value_struct_nested/logfmt.notty")
    o.append('level=info msg=msg key="{Name:n Inner:{A:1 B:2}}"\n')
    o.append("record/value_struct_nested/text.notty")
    o.append('INFO  msg key="{Name:n Inner:{A:1 B:2}}"\n')
    o.append("record/value_struct_nested/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"{Name:n'
        ' Inner:{A:1 B:2}}"\n'
    )
    o.append("record/value_struct_unexported/json.notty")
    o.append('{"level":"info","msg":"msg","key":{}}\n')
    o.append("record/value_struct_unexported/logfmt.notty")
    o.append("level=info msg=msg key={foo:bar}\n")
    o.append("record/value_struct_unexported/text.notty")
    o.append("INFO  msg key={foo:bar}\n")
    o.append("record/value_struct_unexported/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m{foo:bar}\n")
    o.append("record/value_struct_unexported_space/json.notty")
    o.append('{"level":"info","msg":"msg","key":{}}\n')
    o.append("record/value_struct_unexported_space/logfmt.notty")
    o.append('level=info msg=msg key="{foo:bar baz}"\n')
    o.append("record/value_struct_unexported_space/text.notty")
    o.append('INFO  msg key="{foo:bar baz}"\n')
    o.append("record/value_struct_unexported_space/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"{foo:bar baz}"\n'
    )
    o.append("record/value_time/json.notty")
    o.append('{"level":"info","msg":"msg","key":"1970-01-01 00:00:00 +0000 UTC"}\n')
    o.append("record/value_time/logfmt.notty")
    o.append("level=info msg=msg key=1970-01-01T00:00:00Z\n")
    o.append("record/value_time/text.notty")
    o.append('INFO  msg key="1970-01-01 00:00:00 +0000 UTC"\n')
    o.append("record/value_time/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  msg \x1b[2mkey\x1b[m\x1b[2m=\x1b[m"1970-01-01'
        ' 00:00:00 +0000 UTC"\n'
    )
    o.append("record/value_uint64_max/json.notty")
    o.append('{"level":"info","msg":"msg","key":18446744073709551615}\n')
    o.append("record/value_uint64_max/logfmt.notty")
    o.append("level=info msg=msg key=18446744073709551615\n")
    o.append("record/value_uint64_max/text.notty")
    o.append("INFO  msg key=18446744073709551615\n")
    o.append("record/value_uint64_max/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  msg"
        " \x1b[2mkey\x1b[m\x1b[2m=\x1b[m18446744073709551615\n"
    )
    return o^


def goldens_styles() -> List[String]:
    var o = List[String]()
    o.append("styles/custom_level_funky/text.ansi")
    o.append("\x1b[1mFUNKY\x1b[m foobar\n")
    o.append("styles/custom_level_funky/text.ansi256")
    o.append("\x1b[1mFUNKY\x1b[m foobar\n")
    o.append("styles/custom_level_funky/text.ascii")
    o.append("\x1b[1mFUNKY\x1b[m foobar\n")
    o.append("styles/custom_level_funky/text.notty")
    o.append("FUNKY foobar\n")
    o.append("styles/custom_level_funky/text.truecolor")
    o.append("\x1b[1mFUNKY\x1b[m foobar\n")
    o.append("styles/custom_level_styled_name_empty/json.ansi")
    o.append('{"level":"","msg":"m"}\n')
    o.append("styles/custom_level_styled_name_empty/json.ansi256")
    o.append('{"level":"","msg":"m"}\n')
    o.append("styles/custom_level_styled_name_empty/json.ascii")
    o.append('{"level":"","msg":"m"}\n')
    o.append("styles/custom_level_styled_name_empty/json.notty")
    o.append('{"level":"","msg":"m"}\n')
    o.append("styles/custom_level_styled_name_empty/json.truecolor")
    o.append('{"level":"","msg":"m"}\n')
    o.append("styles/custom_level_styled_name_empty/logfmt.ansi")
    o.append("level= msg=m\n")
    o.append("styles/custom_level_styled_name_empty/logfmt.ansi256")
    o.append("level= msg=m\n")
    o.append("styles/custom_level_styled_name_empty/logfmt.ascii")
    o.append("level= msg=m\n")
    o.append("styles/custom_level_styled_name_empty/logfmt.notty")
    o.append("level= msg=m\n")
    o.append("styles/custom_level_styled_name_empty/logfmt.truecolor")
    o.append("level= msg=m\n")
    o.append("styles/custom_level_styled_name_empty/text.ansi")
    o.append("TWO m\n")
    o.append("styles/custom_level_styled_name_empty/text.ansi256")
    o.append("TWO m\n")
    o.append("styles/custom_level_styled_name_empty/text.ascii")
    o.append("TWO m\n")
    o.append("styles/custom_level_styled_name_empty/text.notty")
    o.append("TWO m\n")
    o.append("styles/custom_level_styled_name_empty/text.truecolor")
    o.append("TWO m\n")
    o.append("styles/element_styles/text.ansi")
    o.append(
        "\x1b[31m2023/09/14 13:45:30\x1b[m \x1b[1;92mINFO\x1b[m "
        " \x1b[32m<file.go:1>\x1b[m \x1b[33mp:\x1b[m \x1b[36mmsg\x1b[m"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("styles/element_styles/text.ansi256")
    o.append(
        "\x1b[31m2023/09/14 13:45:30\x1b[m \x1b[1;38;5;86mINFO\x1b[m "
        " \x1b[32m<file.go:1>\x1b[m \x1b[33mp:\x1b[m \x1b[38;5;23mmsg\x1b[m"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("styles/element_styles/text.ascii")
    o.append(
        "\x1b[m2023/09/14 13:45:30\x1b[m \x1b[1mINFO\x1b[m  \x1b[m<file.go:1>\x1b[m"
        " \x1b[mp:\x1b[m \x1b[mmsg\x1b[m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("styles/element_styles/text.notty")
    o.append("2023/09/14 13:45:30 INFO  <file.go:1> p: msg k=v\n")
    o.append("styles/element_styles/text.truecolor")
    o.append(
        "\x1b[31m2023/09/14 13:45:30\x1b[m \x1b[1;38;5;86mINFO\x1b[m "
        " \x1b[32m<file.go:1>\x1b[m \x1b[33mp:\x1b[m \x1b[38;2;18;52;86mmsg\x1b[m"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("styles/keys_style/text.ansi")
    o.append(
        "\x1b[1;92mINFO\x1b[m  m \x1b[91mk\x1b[m\x1b[34m=\x1b[mv"
        " \x1b[3mother\x1b[m\x1b[34m=\x1b[mw\n"
    )
    o.append("styles/keys_style/text.ansi256")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[38;5;196mk\x1b[m\x1b[34m=\x1b[mv"
        " \x1b[3mother\x1b[m\x1b[34m=\x1b[mw\n"
    )
    o.append("styles/keys_style/text.ascii")
    o.append(
        "\x1b[1mINFO\x1b[m  m \x1b[mk\x1b[m\x1b[m=\x1b[mv"
        " \x1b[3mother\x1b[m\x1b[m=\x1b[mw\n"
    )
    o.append("styles/keys_style/text.notty")
    o.append("INFO  m k=v other=w\n")
    o.append("styles/keys_style/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[38;2;255;0;0mk\x1b[m\x1b[34m=\x1b[mv"
        " \x1b[3mother\x1b[m\x1b[34m=\x1b[mw\n"
    )
    o.append("styles/level_badge_wide/text.ansi")
    o.append("\x1b[1mINFOR\x1b[m\n\x1b[1mMATIO\x1b[m\n\x1b[1mN\x1b[m     m\n")
    o.append("styles/level_badge_wide/text.ansi256")
    o.append("\x1b[1mINFOR\x1b[m\n\x1b[1mMATIO\x1b[m\n\x1b[1mN\x1b[m     m\n")
    o.append("styles/level_badge_wide/text.ascii")
    o.append("\x1b[1mINFOR\x1b[m\n\x1b[1mMATIO\x1b[m\n\x1b[1mN\x1b[m     m\n")
    o.append("styles/level_badge_wide/text.notty")
    o.append("INFOR\nMATIO\nN     m\n")
    o.append("styles/level_badge_wide/text.truecolor")
    o.append("\x1b[1mINFOR\x1b[m\n\x1b[1mMATIO\x1b[m\n\x1b[1mN\x1b[m     m\n")
    o.append("styles/level_style_empty_string/text.ansi")
    o.append(" m\n")
    o.append("styles/level_style_empty_string/text.ansi256")
    o.append(" m\n")
    o.append("styles/level_style_empty_string/text.ascii")
    o.append(" m\n")
    o.append("styles/level_style_empty_string/text.notty")
    o.append(" m\n")
    o.append("styles/level_style_empty_string/text.truecolor")
    o.append(" m\n")
    o.append("styles/level_style_removed/json.ansi")
    o.append('{"msg":"m","k":"v"}\n')
    o.append("styles/level_style_removed/json.ansi256")
    o.append('{"msg":"m","k":"v"}\n')
    o.append("styles/level_style_removed/json.ascii")
    o.append('{"msg":"m","k":"v"}\n')
    o.append("styles/level_style_removed/json.notty")
    o.append('{"msg":"m","k":"v"}\n')
    o.append("styles/level_style_removed/json.truecolor")
    o.append('{"msg":"m","k":"v"}\n')
    o.append("styles/level_style_removed/logfmt.ansi")
    o.append("msg=m k=v\n")
    o.append("styles/level_style_removed/logfmt.ansi256")
    o.append("msg=m k=v\n")
    o.append("styles/level_style_removed/logfmt.ascii")
    o.append("msg=m k=v\n")
    o.append("styles/level_style_removed/logfmt.notty")
    o.append("msg=m k=v\n")
    o.append("styles/level_style_removed/logfmt.truecolor")
    o.append("msg=m k=v\n")
    o.append("styles/level_style_removed/text.ansi")
    o.append("m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/level_style_removed/text.ansi256")
    o.append("m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/level_style_removed/text.ascii")
    o.append("m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/level_style_removed/text.notty")
    o.append("m k=v\n")
    o.append("styles/level_style_removed/text.truecolor")
    o.append("m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/set_styles_nil/text.ansi")
    o.append("\x1b[1;92mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/set_styles_nil/text.ansi256")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/set_styles_nil/text.ascii")
    o.append("\x1b[1mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/set_styles_nil/text.notty")
    o.append("INFO  m k=v\n")
    o.append("styles/set_styles_nil/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("styles/value_styles_empty/text.ansi")
    o.append(
        '\x1b[1;92mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m""\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_empty/text.ansi256")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m""\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_empty/text.ascii")
    o.append(
        '\x1b[1mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m""\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_empty/text.notty")
    o.append('INFO  m key1="" key3=""\n')
    o.append("styles/value_styles_empty/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m""\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_fields/text.ansi")
    o.append(
        "\x1b[1;92mINFO\x1b[m  info \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        " \x1b[2mkey2\x1b[m\x1b[2m=\x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_fields/text.ansi256")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  info"
        " \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        " \x1b[2mkey2\x1b[m\x1b[2m=\x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_fields/text.ascii")
    o.append(
        "\x1b[1mINFO\x1b[m  info \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        " \x1b[2mkey2\x1b[m\x1b[2m=\x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_fields/text.notty")
    o.append("INFO  info key1=val1 key2=val2\n")
    o.append("styles/value_styles_fields/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  info"
        " \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        " \x1b[2mkey2\x1b[m\x1b[2m=\x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_multiline/text.ansi")
    o.append(
        "\x1b[1;91mERROR\x1b[m info\n  \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1mval1\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_multiline/text.ansi256")
    o.append(
        "\x1b[1;38;5;204mERROR\x1b[m info\n  \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m "
        " │ \x1b[m\x1b[1mval1\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_multiline/text.ascii")
    o.append(
        "\x1b[1mERROR\x1b[m info\n  \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1mval1\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_multiline/text.notty")
    o.append("ERROR info\n  key1=\n  │ val1\n  │ val2\n")
    o.append("styles/value_styles_multiline/text.truecolor")
    o.append(
        "\x1b[1;38;5;204mERROR\x1b[m info\n  \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\n\x1b[2m "
        " │ \x1b[m\x1b[1mval1\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mval2\x1b[m\n"
    )
    o.append("styles/value_styles_multiline_values_key/text.ansi")
    o.append(
        "\x1b[1;92mINFO\x1b[m  m\n  \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1ma\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mb\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1;4;4mc\x1b[m\n"
    )
    o.append("styles/value_styles_multiline_values_key/text.ansi256")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1ma\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mb\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1;4;4mc\x1b[m\n"
    )
    o.append("styles/value_styles_multiline_values_key/text.ascii")
    o.append(
        "\x1b[1mINFO\x1b[m  m\n  \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1ma\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mb\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1;4;4mc\x1b[m\n"
    )
    o.append("styles/value_styles_multiline_values_key/text.notty")
    o.append("INFO  m\n  key3=\n  │ a\n  │ b\n  │ c\n")
    o.append("styles/value_styles_multiline_values_key/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m\n  \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1ma\x1b[m\n\x1b[2m  │ \x1b[m\x1b[1mb\x1b[m\n\x1b[2m  │"
        " \x1b[m\x1b[1;4;4mc\x1b[m\n"
    )
    o.append("styles/value_styles_odd/text.ansi")
    o.append(
        "\x1b[1;92mINFO\x1b[m  info \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mm\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4mn\x1b[m\x1b[1;4;4mg\x1b[m\x1b[4m'
        ' \x1b[m\x1b[1;4;4mv\x1b[m\x1b[1;4;4ma\x1b[m\x1b[1;4;4ml\x1b[m\x1b[1;4;4mu\x1b[m\x1b[1;4;4me\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_odd/text.ansi256")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  info"
        " \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mm\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4mn\x1b[m\x1b[1;4;4mg\x1b[m\x1b[4m'
        ' \x1b[m\x1b[1;4;4mv\x1b[m\x1b[1;4;4ma\x1b[m\x1b[1;4;4ml\x1b[m\x1b[1;4;4mu\x1b[m\x1b[1;4;4me\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_odd/text.ascii")
    o.append(
        "\x1b[1mINFO\x1b[m  info \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mm\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4mn\x1b[m\x1b[1;4;4mg\x1b[m\x1b[4m'
        ' \x1b[m\x1b[1;4;4mv\x1b[m\x1b[1;4;4ma\x1b[m\x1b[1;4;4ml\x1b[m\x1b[1;4;4mu\x1b[m\x1b[1;4;4me\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_odd/text.notty")
    o.append('INFO  info key1=val1 key3="missing value"\n')
    o.append("styles/value_styles_odd/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  info"
        " \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1mval1\x1b[m"
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mm\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4ms\x1b[m\x1b[1;4;4mi\x1b[m\x1b[1;4;4mn\x1b[m\x1b[1;4;4mg\x1b[m\x1b[4m'
        ' \x1b[m\x1b[1;4;4mv\x1b[m\x1b[1;4;4ma\x1b[m\x1b[1;4;4ml\x1b[m\x1b[1;4;4mu\x1b[m\x1b[1;4;4me\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_quoted/text.ansi")
    o.append(
        '\x1b[1;92mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m"a b"\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mx\x1b[m\x1b[1;4;4m=\x1b[m\x1b[1;4;4my\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_quoted/text.ansi256")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m"a b"\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mx\x1b[m\x1b[1;4;4m=\x1b[m\x1b[1;4;4my\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_quoted/text.ascii")
    o.append(
        '\x1b[1mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m"a b"\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mx\x1b[m\x1b[1;4;4m=\x1b[m\x1b[1;4;4my\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    o.append("styles/value_styles_quoted/text.notty")
    o.append('INFO  m key1="a b" key3="x=y"\n')
    o.append("styles/value_styles_quoted/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2mkey1\x1b[m\x1b[2m=\x1b[m\x1b[1m"a b"\x1b[m'
        ' \x1b[2mkey3\x1b[m\x1b[2m=\x1b[m\x1b[1;4;4m"\x1b[m\x1b[1;4;4mx\x1b[m\x1b[1;4;4m=\x1b[m\x1b[1;4;4my\x1b[m\x1b[1;4;4m"\x1b[m\n'
    )
    return o^


def goldens_profiles() -> List[String]:
    var o = List[String]()
    o.append("profiles/all_elements/text.ansi")
    o.append(
        "2023/09/14 13:45:30 \x1b[1;92mINFO\x1b[m  \x1b[2m<file.go:1>\x1b[m"
        " \x1b[1;2mpre:\x1b[m msg \x1b[2ma\x1b[m\x1b[2m=\x1b[m1"
        ' \x1b[2mq\x1b[m\x1b[2m=\x1b[m"x y"\n  \x1b[2mm\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │'
        ' \x1b[ml1\n\x1b[2m  │ \x1b[ml2\n \x1b[2mz\x1b[m\x1b[2m=\x1b[m""\n'
    )
    o.append("profiles/all_elements/text.ansi256")
    o.append(
        "2023/09/14 13:45:30 \x1b[1;38;5;86mINFO\x1b[m  \x1b[2m<file.go:1>\x1b[m"
        " \x1b[1;2mpre:\x1b[m msg \x1b[2ma\x1b[m\x1b[2m=\x1b[m1"
        ' \x1b[2mq\x1b[m\x1b[2m=\x1b[m"x y"\n  \x1b[2mm\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │'
        ' \x1b[ml1\n\x1b[2m  │ \x1b[ml2\n \x1b[2mz\x1b[m\x1b[2m=\x1b[m""\n'
    )
    o.append("profiles/all_elements/text.ascii")
    o.append(
        "2023/09/14 13:45:30 \x1b[1mINFO\x1b[m  \x1b[2m<file.go:1>\x1b[m"
        " \x1b[1;2mpre:\x1b[m msg \x1b[2ma\x1b[m\x1b[2m=\x1b[m1"
        ' \x1b[2mq\x1b[m\x1b[2m=\x1b[m"x y"\n  \x1b[2mm\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │'
        ' \x1b[ml1\n\x1b[2m  │ \x1b[ml2\n \x1b[2mz\x1b[m\x1b[2m=\x1b[m""\n'
    )
    o.append("profiles/all_elements/text.notty")
    o.append(
        '2023/09/14 13:45:30 INFO  <file.go:1> pre: msg a=1 q="x y"\n  m=\n  │ l1\n  │'
        ' l2\n z=""\n'
    )
    o.append("profiles/all_elements/text.truecolor")
    o.append(
        "2023/09/14 13:45:30 \x1b[1;38;5;86mINFO\x1b[m  \x1b[2m<file.go:1>\x1b[m"
        " \x1b[1;2mpre:\x1b[m msg \x1b[2ma\x1b[m\x1b[2m=\x1b[m1"
        ' \x1b[2mq\x1b[m\x1b[2m=\x1b[m"x y"\n  \x1b[2mm\x1b[m\x1b[2m=\x1b[m\n\x1b[2m  │'
        ' \x1b[ml1\n\x1b[2m  │ \x1b[ml2\n \x1b[2mz\x1b[m\x1b[2m=\x1b[m""\n'
    )
    o.append("profiles/levels_all/text.ansi")
    o.append(
        "\x1b[1;94mDEBUG\x1b[m debug"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;92mINFO\x1b[m  info"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;92mWARN\x1b[m  warn"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;91mERROR\x1b[m error"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\nprint \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("profiles/levels_all/text.ansi256")
    o.append(
        "\x1b[1;38;5;63mDEBUG\x1b[m debug"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;86mINFO\x1b[m  info"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;192mWARN\x1b[m  warn"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;204mERROR\x1b[m error"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\nprint \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("profiles/levels_all/text.ascii")
    o.append(
        "\x1b[1mDEBUG\x1b[m debug \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1mINFO\x1b[m "
        " info \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1mWARN\x1b[m  warn"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1mERROR\x1b[m error"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\nprint \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("profiles/levels_all/text.notty")
    o.append(
        "DEBUG debug k=v\nINFO  info k=v\nWARN  warn k=v\nERROR error k=v\nprint k=v\n"
    )
    o.append("profiles/levels_all/text.truecolor")
    o.append(
        "\x1b[1;38;5;63mDEBUG\x1b[m debug"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;86mINFO\x1b[m  info"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;192mWARN\x1b[m  warn"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n\x1b[1;38;5;204mERROR\x1b[m error"
        " \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\nprint \x1b[2mk\x1b[m\x1b[2m=\x1b[mv\n"
    )
    o.append("profiles/raw_ansi_in_value/text.ansi")
    o.append(
        "\x1b[1;92mINFO\x1b[m  \x1b[1mbold\x1b[m"
        ' \x1b[2mk\x1b[m\x1b[2m=\x1b[m"\\x1b[31mred\\x1b[0m"\n'
    )
    o.append("profiles/raw_ansi_in_value/text.ansi256")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  \x1b[1mbold\x1b[m"
        ' \x1b[2mk\x1b[m\x1b[2m=\x1b[m"\\x1b[31mred\\x1b[0m"\n'
    )
    o.append("profiles/raw_ansi_in_value/text.ascii")
    o.append(
        "\x1b[1mINFO\x1b[m  \x1b[1mbold\x1b[m"
        ' \x1b[2mk\x1b[m\x1b[2m=\x1b[m"\\x1b[31mred\\x1b[0m"\n'
    )
    o.append("profiles/raw_ansi_in_value/text.notty")
    o.append('INFO  bold k="\\x1b[31mred\\x1b[0m"\n')
    o.append("profiles/raw_ansi_in_value/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  \x1b[1mbold\x1b[0m"
        ' \x1b[2mk\x1b[m\x1b[2m=\x1b[m"\\x1b[31mred\\x1b[0m"\n'
    )
    return o^


def goldens_sublogger() -> List[String]:
    var o = List[String]()
    o.append("sublogger/child_setters_isolated/json.notty")
    o.append(
        '{"level":"info","prefix":"C","msg":"child"}\n{"level":"info","msg":"parent"}\n'
    )
    o.append("sublogger/child_setters_isolated/logfmt.notty")
    o.append('{"level":"info","prefix":"C","msg":"child"}\nlevel=info msg=parent\n')
    o.append("sublogger/child_setters_isolated/text.notty")
    o.append('{"level":"info","prefix":"C","msg":"child"}\nINFO  parent\n')
    o.append("sublogger/child_setters_isolated/text.truecolor")
    o.append(
        '{"level":"info","prefix":"C","msg":"child"}\n\x1b[1;38;5;86mINFO\x1b[m '
        " parent\n"
    )
    o.append("sublogger/shared_sink/json.notty")
    o.append(
        '{"level":"info","msg":"1"}\n{"level":"info","msg":"2","child":true}\n{"level":"info","msg":"3"}\n'
    )
    o.append("sublogger/shared_sink/logfmt.notty")
    o.append("level=info msg=1\nlevel=info msg=2 child=true\nlevel=info msg=3\n")
    o.append("sublogger/shared_sink/text.notty")
    o.append("INFO  1\nINFO  2 child=true\nINFO  3\n")
    o.append("sublogger/shared_sink/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  1\n\x1b[1;38;5;86mINFO\x1b[m  2"
        " \x1b[2mchild\x1b[m\x1b[2m=\x1b[mtrue\n\x1b[1;38;5;86mINFO\x1b[m  3\n"
    )
    o.append("sublogger/snapshot_config/json.notty")
    o.append(
        '{"level":"info","msg":"child","c":1}\n{"time":"2023/09/14'
        ' 13:45:30","level":"error","prefix":"P","msg":"parent"}\n'
    )
    o.append("sublogger/snapshot_config/logfmt.notty")
    o.append(
        'level=info msg=child c=1\ntime="2023/09/14 13:45:30" level=error prefix=P'
        " msg=parent\n"
    )
    o.append("sublogger/snapshot_config/text.notty")
    o.append("INFO  child c=1\n2023/09/14 13:45:30 ERROR P: parent\n")
    o.append("sublogger/snapshot_config/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  child \x1b[2mc\x1b[m\x1b[2m=\x1b[m1\n2023/09/14"
        " 13:45:30 \x1b[1;38;5;204mERROR\x1b[m \x1b[1;2mP:\x1b[m parent\n"
    )
    o.append("sublogger/styles_maps_shared/text.ansi256")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[38;5;196mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("sublogger/styles_maps_shared/text.notty")
    o.append("INFO  m k=v\n")
    o.append("sublogger/styles_maps_shared/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m \x1b[38;2;255;0;0mk\x1b[m\x1b[2m=\x1b[mv\n")
    o.append("sublogger/with_fields/json.notty")
    o.append('{"level":"info","msg":"info","foo":"bar","foobar":"baz"}\n')
    o.append("sublogger/with_fields/logfmt.notty")
    o.append("level=info msg=info foo=bar foobar=baz\n")
    o.append("sublogger/with_fields/text.notty")
    o.append("INFO  info foo=bar foobar=baz\n")
    o.append("sublogger/with_fields/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  info \x1b[2mfoo\x1b[m\x1b[2m=\x1b[mbar"
        " \x1b[2mfoobar\x1b[m\x1b[2m=\x1b[mbaz\n"
    )
    o.append("sublogger/with_nested/json.notty")
    o.append('{"level":"info","msg":"m","a":1,"b":2}\n{"level":"info","msg":"p"}\n')
    o.append("sublogger/with_nested/logfmt.notty")
    o.append("level=info msg=m a=1 b=2\nlevel=info msg=p\n")
    o.append("sublogger/with_nested/text.notty")
    o.append("INFO  m a=1 b=2\nINFO  p\n")
    o.append("sublogger/with_nested/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2ma\x1b[m\x1b[2m=\x1b[m1"
        " \x1b[2mb\x1b[m\x1b[2m=\x1b[m2\n\x1b[1;38;5;86mINFO\x1b[m  p\n"
    )
    o.append("sublogger/with_no_args/json.notty")
    o.append('{"level":"info","msg":"info"}\n')
    o.append("sublogger/with_no_args/logfmt.notty")
    o.append("level=info msg=info\n")
    o.append("sublogger/with_no_args/text.notty")
    o.append("INFO  info\n")
    o.append("sublogger/with_no_args/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  info\n")
    o.append("sublogger/with_odd/json.notty")
    o.append(
        '{"level":"info","msg":"m","a":"missing'
        ' value","b":"c"}\n{"level":"info","msg":"m","a":"missing value","b":"missing'
        ' value"}\n'
    )
    o.append("sublogger/with_odd/logfmt.notty")
    o.append(
        'level=info msg=m a="missing value" b=c\nlevel=info msg=m a="missing value"'
        ' b="missing value"\n'
    )
    o.append("sublogger/with_odd/text.notty")
    o.append(
        'INFO  m a="missing value" b=c\nINFO  m a="missing value" b="missing value"\n'
    )
    o.append("sublogger/with_odd/text.truecolor")
    o.append(
        '\x1b[1;38;5;86mINFO\x1b[m  m \x1b[2ma\x1b[m\x1b[2m=\x1b[m"missing value"'
        " \x1b[2mb\x1b[m\x1b[2m=\x1b[mc\n\x1b[1;38;5;86mINFO\x1b[m  m"
        ' \x1b[2ma\x1b[m\x1b[2m=\x1b[m"missing value"'
        ' \x1b[2mb\x1b[m\x1b[2m=\x1b[m"missing value"\n'
    )
    o.append("sublogger/with_prefix_empty/json.notty")
    o.append('{"level":"info","msg":"m"}\n')
    o.append("sublogger/with_prefix_empty/logfmt.notty")
    o.append("level=info msg=m\n")
    o.append("sublogger/with_prefix_empty/text.notty")
    o.append("INFO  m\n")
    o.append("sublogger/with_prefix_empty/text.truecolor")
    o.append("\x1b[1;38;5;86mINFO\x1b[m  m\n")
    o.append("sublogger/with_prefix_replaces/json.notty")
    o.append(
        '{"level":"info","prefix":"b","msg":"m"}\n{"level":"info","prefix":"a","msg":"p"}\n'
    )
    o.append("sublogger/with_prefix_replaces/logfmt.notty")
    o.append("level=info prefix=b msg=m\nlevel=info prefix=a msg=p\n")
    o.append("sublogger/with_prefix_replaces/text.notty")
    o.append("INFO  b: m\nINFO  a: p\n")
    o.append("sublogger/with_prefix_replaces/text.truecolor")
    o.append(
        "\x1b[1;38;5;86mINFO\x1b[m  \x1b[1;2mb:\x1b[m m\n\x1b[1;38;5;86mINFO\x1b[m "
        " \x1b[1;2ma:\x1b[m p\n"
    )
    return o^
