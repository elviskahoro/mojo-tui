#!/usr/bin/env python3
"""Generate the W3.1 golden data module for tui (task W3.1, 02 §4.1/§4.2).

Reads the bubbletea goldens checked in under tests/goldens/bubbletea/
(generated upstream from the pinned Go sources; see tests/goldens/README.md)
and emits tests/w31_golden_data.mojo: one plain-Mojo data module the W3.1
test file asserts against, field for field and byte for byte.

Consumed golden rows (requirement IDs in MANIFEST.tsv):

  lifecycle/lifecycle.json (this task's rows only — the same file also pins
  RT-038..RT-041/RT-046 (W3.2, commands), RT-050's Println half (W3.7),
  RT-069..RT-095 scenario rows (W3.4/W3.5) and RT-106 (W3.4); those are
  NOT consumed here):
    RT-001_nil_model                     RT-001
    RT-007_startup_msgs_window_0x0       RT-007
    RT-007_startup_msgs_window_100x40    RT-007
    RT-012_run_twice                     RT-012
    RT-013_kill_before_run               RT-013
    RT-016_send_before_run               RT-016
    RT-017_RT-050_send_println_after_exit (the Send/Quit half is exercised
        here; the Println/Printf half needs W3.7's println API and is
        deferred there)                              RT-017
    RT-018_quit_before_run_preserves_messages           RT-018
    RT-019_quit_during_init              RT-019
    RT-021_kill_during_run               RT-021, RT-026
    RT-022_wait_kill_false / _true       RT-022
    RT-023_quit_cmd                      RT-023
    RT-024_interrupt_cmd                 RT-024
    RT-025_context_cancel / _cause       RT-025
    RT-027_context_implode               RT-027
    RT-033_read_error                    RT-033
  unit/env_msg.json (whole file)         RT-015

No goldens are missing for RT-001..RT-033 beyond the halves named above
(RT-002..RT-006, RT-008..RT-011, RT-014, RT-020, RT-028..RT-032 have no
golden rows by design — issue #20: concurrency and lifecycle plumbing need
headless tests written in tui, which test_w31_program.mojo provides).

Usage: python3 tools/goldens/gen_w31_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "bubbletea")
OUT = os.path.join(ROOT, "tests", "w31_golden_data.mojo")


def mojo_str(s):
    """Escape a Python str as a Mojo string literal."""
    out = []
    for ch in s:
        o = ord(ch)
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif o < 0x20 or o == 0x7F:
            out.append("\\x%02x" % o)
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def strs(xs):
    return "[" + ", ".join(mojo_str(x) for x in xs) + "]"


def err_fields(row):
    """The errInfo fields of a row: nested under 'err' when present."""
    info = row.get("err", row)
    return {
        "error": info.get("error"),
        "is_killed": info.get("is_ErrProgramKilled", False),
        "is_interrupted": info.get("is_ErrInterrupted", False),
        "is_panic": info.get("is_ErrProgramPanic", False),
        "is_context_canceled": info.get("is_context_Canceled", False),
    }


def emit_err(name, row, extra_comment=""):
    f = err_fields(row)
    error = f["error"]
    lines = []
    if extra_comment:
        lines.append("    # " + extra_comment)
    if error is None:
        lines.append("    # error: null (run returned no error)")
        lines.append("    var e = Optional[String](None)")
    else:
        lines.append("    var e = Optional[String](%s)" % mojo_str(error))
    lines.append(
        "    return RunOutcomeError(e, %s, %s, %s, %s)"
        % (f["is_killed"], f["is_interrupted"], f["is_panic"], f["is_context_canceled"])
    )
    body = "\n".join(lines)
    return (
        "def w31_%s() -> RunOutcomeError:\n"
        "    \"\"\"Golden %s.\"\"\"\n"
        "%s\n\n"
    ) % (name, name, body)


def main():
    with open(os.path.join(GOLD, "lifecycle", "lifecycle.json")) as fh:
        life = json.load(fh)
    with open(os.path.join(GOLD, "unit", "env_msg.json")) as fh:
        env = json.load(fh)

    parts = []
    parts.append(
        '"""GENERATED FILE — do not edit by hand.\n'
        "\n"
        "Goldens for the W3.1 tests (task W3.1, 02-runtime 4.1/4.2),\n"
        "converted from the bubbletea goldens checked in under\n"
        "tests/goldens/bubbletea/ (see tests/goldens/README.md for\n"
        "provenance). Regenerate with\n"
        "    python3 tools/goldens/gen_w31_data.py\n"
        "\n"
        "Rows consumed: lifecycle/lifecycle.json (RT-001, RT-007 (both\n"
        "windows), RT-012, RT-013, RT-016, RT-017 (Send/Quit half),\n"
        "RT-018, RT-019, RT-021/RT-026, RT-022 (both), RT-023, RT-024,\n"
        "RT-025 (both), RT-027, RT-033) and unit/env_msg.json (RT-015,\n"
        "whole file). The lifecycle rows for RT-038..RT-041/RT-046 (W3.2),\n"
        "RT-050's Println half (W3.7), RT-069..RT-095 (W3.4/W3.5) and\n"
        "RT-106 (W3.4) belong to later tasks and are not converted.\n"
        '"""\n\n'
        "from std.collections import List\n\n\n"
        "@fieldwise_init\n"
        "struct RunOutcomeError(Copyable, Movable):\n"
        "    \"\"\"One lifecycle.json errInfo row.\"\"\"\n"
        "\n"
        "    var error: Optional[String]\n"
        "    var is_killed: Bool\n"
        "    var is_interrupted: Bool\n"
        "    var is_panic: Bool\n"
        "    var is_context_canceled: Bool\n\n\n"
        "@fieldwise_init\n"
        "struct EnvLookup(Copyable, Movable):\n"
        "    \"\"\"One unit/env_msg.json lookup row.\"\"\"\n"
        "\n"
        "    var key: String\n"
        "    var getenv: String\n"
        "    var lookup_value: String\n"
        "    var lookup_found: Bool\n\n\n"
        "def _strs(*xs: String) -> List[String]:\n"
        "    var out = List[String](capacity=len(xs))\n"
        "    for s in xs:\n"
        "        out.append(String(s))\n"
        "    return out^\n"
    )

    # --- errInfo rows -------------------------------------------------
    parts.append(emit_err("nil_model", life["RT-001_nil_model"]))
    parts.append(emit_err("kill_before_run", life["RT-013_kill_before_run"]))
    parts.append(emit_err("kill_during_run", life["RT-021_kill_during_run"]))
    parts.append(emit_err("quit_cmd", life["RT-023_quit_cmd"]))
    parts.append(emit_err("interrupt_cmd", life["RT-024_interrupt_cmd"]))
    parts.append(emit_err("context_cancel", life["RT-025_context_cancel"]))
    parts.append(
        emit_err(
            "context_cancel_cause",
            life["RT-025_context_cancel_cause"],
            "is_custom_cause: false (golden); the port models no cause.",
        )
    )
    parts.append(emit_err("context_implode", life["RT-027_context_implode"]))
    parts.append(emit_err("read_error", life["RT-033_read_error"]))
    parts.append(emit_err("wait_kill_false", life["RT-022_wait_kill_false"]))
    parts.append(emit_err("wait_kill_true", life["RT-022_wait_kill_true"]))

    # --- misc rows ----------------------------------------------------
    r = life["RT-012_run_twice"]
    parts.append(
        "def w31_run_twice_tags() -> List[String]:\n"
        '    """Golden RT-012_run_twice update_tags (both errors null)."""\n'
        "    return _strs(%s)\n\n" % ", ".join(mojo_str(t) for t in r["update_tags"])
    )

    for ws in ("0x0", "100x40"):
        r = life["RT-007_startup_msgs_window_%s" % ws]
        parts.append(
            "def w31_startup_msgs_%s() -> List[String]:\n"
            '    """Golden RT-007_startup_msgs_window_%s msgs_sorted."""\n'
            "    return _strs(%s)\n\n"
            % (
                ws.replace("x", "_"),
                ws,
                ", ".join(mojo_str(t) for t in r["msgs_sorted"]),
            )
        )

    parts.append(
        "def w31_send_before_run_tags() -> List[String]:\n"
        '    """Golden RT-016_send_before_run update_tags."""\n'
        "    return _strs(%s)\n\n"
        % ", ".join(mojo_str(t) for t in life["RT-016_send_before_run"]["update_tags"])
    )

    r = life["RT-017_RT-050_send_println_after_exit"]
    parts.append(
        "def w31_send_after_exit_tags() -> List[String]:\n"
        '    """Golden RT-017_RT-050 update_tags: [] — nothing delivered."""\n'
        "    return _strs(%s)\n\n"
        % ", ".join(mojo_str(t) for t in r["update_tags"])
    )

    parts.append(
        "def w31_quit_before_run_tags() -> List[String]:\n"
        '    """Golden RT-018_quit_before_run_preserves_messages update_tags."""\n'
        "    return _strs(%s)\n\n"
        % ", ".join(
            mojo_str(t) for t in life["RT-018_quit_before_run_preserves_messages"]["update_tags"]
        )
    )

    # --- env_msg.json (whole file) ------------------------------------
    parts.append(
        "def w31_env_msg_environ() -> List[String]:\n"
        '    """Golden unit/env_msg.json environ."""\n'
        "    return _strs(%s)\n\n"
        % ", ".join(mojo_str(e) for e in env["environ"])
    )
    rows = []
    for lk in env["lookups"]:
        rows.append(
            "    out.append(\n"
            "        EnvLookup(\n"
            "            key=%s,\n"
            "            getenv=%s,\n"
            "            lookup_value=%s,\n"
            "            lookup_found=%s,\n"
            "        )\n"
            "    )"
            % (
                mojo_str(lk["key"]),
                mojo_str(lk["Getenv"]),
                mojo_str(lk["LookupEnv_value"]),
                "True" if lk["LookupEnv_found"] else "False",
            )
        )
    parts.append(
        "def w31_env_msg_lookups() -> List[EnvLookup]:\n"
        '    """Golden unit/env_msg.json lookups (whole table)."""\n'
        "    var out = List[EnvLookup](capacity=%d)\n" % len(rows)
        + "\n".join(rows)
        + "\n    return out^\n\n"
    )

    parts.append(
        "def w31_is_custom_cause() -> Bool:\n"
        '    """Golden RT-025_context_cancel_cause is_custom_cause: false."""\n'
        "    return %s\n\n"
        % ("True" if life["RT-025_context_cancel_cause"]["is_custom_cause"] else "False")
    )

    with open(OUT, "w") as fh:
        fh.write("".join(parts))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
