"""GENERATED FILE — do not edit by hand.

W3.8 log golden cases, embedded as Mojo source because the Mojo test
runner has no golden-file reader (tests/tone_golden_data.mojo set this
precedent). Regenerate with `python3 scripts/gen_w38_log_cases.py`.

Source: tests/goldens/bubbletea/unit/log_to_file.json (MANIFEST row pins
RT-156, RT-157, RT-158) — prefix spacing through LogToFileWith with
`log.New(_, "", 0)`, plus the two-open append case. The file_mode column
(0600) is asserted in-process by tests/test_w38_tea_logging.mojo via
std.os.stat (which hides the macOS/Linux stat(2) layout difference).
"""

from std.collections import List


@fieldwise_init
struct W38PrefixCase(Copyable, Movable):
    var prefix: String
    var logger_prefix: String
    var file_content: String


def w38_prefix_cases() -> List[W38PrefixCase]:
    """The golden's prefix_cases rows, in file order."""
    var cases = List[W38PrefixCase]()
    cases.append(
        W38PrefixCase(
            prefix="",
            logger_prefix="",
            file_content="message\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="debug",
            logger_prefix="debug ",
            file_content="debug message\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="debug ",
            logger_prefix="debug ",
            file_content="debug message\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="debug\t",
            logger_prefix="debug\t",
            file_content="debug\tmessage\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="debug:",
            logger_prefix="debug: ",
            file_content="debug: message\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="日本",
            logger_prefix="日本 ",
            file_content="日本 message\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="x\n",
            logger_prefix="x\n",
            file_content="x\nmessage\n",
        )
    )
    cases.append(
        W38PrefixCase(
            prefix="trailing nbsp ",
            logger_prefix="trailing nbsp ",
            file_content="trailing nbsp message\n",
        )
    )
    return cases^


def w38_append_content() -> String:
    """The golden's append_two_opens file content (two LogToFileWith
    rounds with prefix "p", messages "first" then "second")."""
    return "p first\np second\n"
