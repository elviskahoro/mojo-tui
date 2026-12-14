#!/usr/bin/env python3
"""Generate tests/bubbles_golden_data.mojo from the D16 bubbles goldens.

Mojo tests have no JSON reader, so (like tools/tone/gen_tables.py) the golden
expectations are embedded as Mojo source. Sources, all under
tests/goldens/bubbles/ (generated from charmbracelet/bubbles@1deada9):

  timer/duration_strings.json   CMP-TMR-008
  timer/countdown_*.json        CMP-TMR-001/002/005/009
  timer/routing_start_stop.json CMP-TMR-004/005
  stopwatch/interval_1s.json    CMP-SW-003..006
  spinner/builtin.json          CMP-SPN-001
  spinner/routing.json          CMP-SPN-003/004/006
  paginator/{set_total_pages,slice_bounds,keys_and_views}.json  CMP-PAG-*

Usage: python3 tools/bubbles/gen_golden_data.py
"""

from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
G = REPO / "tests" / "goldens" / "bubbles"
OUT = REPO / "tests" / "bubbles_golden_data.mojo"


def load(rel):
    return json.loads((G / rel).read_text())


def s(v: str) -> str:
    return json.dumps(v, ensure_ascii=False)


def b(v: bool) -> str:
    return "True" if v else "False"


lines = []
w = lines.append
w('"""GENERATED FILE — do not edit by hand.')
w("")
w("Golden expectations for the bubbles tests, embedded as Mojo source because")
w("the Mojo test runner has no JSON reader. Regenerate with")
w("`python3 tools/bubbles/gen_golden_data.py`. Sources: tests/goldens/bubbles/")
w('(D16, generated from charmbracelet/bubbles@1deada9)."""')
w("")
w("from std.collections import List")
w("")
w("")
w("@fieldwise_init")
w("struct DurCase(Copyable, Movable):")
w("    var ns: Int")
w("    var view: String")
w("")
w("")
w("@fieldwise_init")
w("struct Step(Copyable, Movable):")
w("    var step: String")
w("    var view: String")
w("    var running: Bool")
w("    var timedout: Bool")
w("    var returned_cmd: Bool")
w("")
w("")
w("def duration_cases() -> List[DurCase]:")
w("    var out = List[DurCase]()")
for r in load("timer/duration_strings.json"):
    w(f"    out.append(DurCase({r['ns']}, {s(r['view'])}))")
w("    return out^")


def steps_fn(name, rows) -> None:
    w("")
    w("")
    w(f"def {name}() -> List[Step]:")
    w("    var out = List[Step]()")
    for r in rows:
        w(
            f"    out.append(Step({s(r['step'])}, {s(r['view'])}, {b(r['running'])}, "
            f"{b(r.get('timedout', False))}, {b(r.get('returned_cmd', False))}))",
        )
    w("    return out^")


steps_fn("timer_3s_by_1s", load("timer/countdown_3s_by_1s.json"))
steps_fn("timer_1s_by_100ms", load("timer/countdown_1s_by_100ms.json"))
steps_fn("timer_2500ms_by_1s", load("timer/overshoot_2500ms_by_1s.json"))
steps_fn("timer_routing", load("timer/routing_start_stop.json"))
steps_fn("stopwatch_1s", load("stopwatch/interval_1s.json"))

w("")
w("")
w("@fieldwise_init")
w("struct SpinnerCase(Copyable, Movable):")
w("    var name: String")
w("    var fps_ns: Int")
w("    var frames: List[String]")
w("")
w("")
w("def spinner_cases() -> List[SpinnerCase]:")
w("    var out = List[SpinnerCase]()")
for i, r in enumerate(load("spinner/builtin.json")):
    w(f"    var f{i} = List[String]()")
    for f in r["frames"]:
        w(f"    f{i}.append({s(f)})")
    w(f"    out.append(SpinnerCase({s(r['name'])}, {r['fps_ns']}, f{i}.copy()))")
w("    return out^")

w("")
w("")
w("@fieldwise_init")
w("struct SpinnerRoute(Copyable, Movable):")
w("    var step: String")
w("    var a_view: String")
w("    var b_view: String")
w("    var a_cmd: Bool")
w("    var b_cmd: Bool")
w("")
w("")
w("def spinner_routing() -> List[SpinnerRoute]:")
w("    var out = List[SpinnerRoute]()")
for r in load("spinner/routing.json"):
    w(
        f"    out.append(SpinnerRoute({s(r['step'])}, {s(r['a_view'])}, {s(r['b_view'])}, "
        f"{b(r['a_returned_cmd'])}, {b(r['b_returned_cmd'])}))",
    )
w("    return out^")

w("")
w("")
w("@fieldwise_init")
w("struct PagTotal(Copyable, Movable):")
w("    var per_page: Int")
w("    var items: Int")
w("    var returns: Int")
w("    var total_pages: Int")
w("")
w("")
w("def pag_set_total_pages() -> List[PagTotal]:")
w("    var out = List[PagTotal]()")
for r in load("paginator/set_total_pages.json"):
    w(
        f"    out.append(PagTotal({r['per_page']}, {r['items']}, {r['returns']}, {r['total_pages']}))",
    )
w("    return out^")

w("")
w("")
w("@fieldwise_init")
w("struct PagBounds(Copyable, Movable):")
w("    var page: Int")
w("    var per_page: Int")
w("    var length: Int")
w("    var start: Int")
w("    var end: Int")
w("    var items_on_page: Int")
w("    var on_first: Bool")
w("    var on_last: Bool")
w("")
w("")
w("def pag_slice_bounds() -> List[PagBounds]:")
w("    var out = List[PagBounds]()")
for r in load("paginator/slice_bounds.json"):
    w(
        f"    out.append(PagBounds({r['page']}, {r['per_page']}, {r['length']}, {r['start']}, "
        f"{r['end']}, {r['items_on_page']}, {b(r['on_first_page'])}, {b(r['on_last_page'])}))",
    )
w("    return out^")

w("")
w("")
w("@fieldwise_init")
w("struct PagKey(Copyable, Movable):")
w("    var key: String")
w("    var page: Int")
w("    var arabic: String")
w("    var dots: String")
w("")
w("")
w("def pag_keys_and_views() -> List[PagKey]:")
w("    var out = List[PagKey]()")
for r in load("paginator/keys_and_views.json"):
    w(
        f"    out.append(PagKey({s(r['key'])}, {r['page']}, {s(r['arabic_view'])}, {s(r['dots_view'])}))",
    )
w("    return out^")

OUT.write_text("\n".join(lines) + "\n")
print(f"wrote {OUT.relative_to(REPO)} ({len(lines)} lines)")
