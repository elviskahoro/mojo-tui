#!/usr/bin/env python3
"""Generate tests/w512_cobra_data.mojo from the committed cobra goldens.

Task W5.12 (issue #63, 09-cobra §4.1-§4.6, §4.20): the exec/find goldens
under tests/goldens/cobra/ are ported as data instead of by hand — 200+
cases with byte-exact out/err/error/command_path/changed_flags would be
impossible to transcribe reliably. The generator reads every golden whose
requirement IDs (MANIFEST.tsv) fall in this wave's sections or the
core-support set implemented by the W5.12 tree (see
docs/decisions/w5-12-cobra-core.md), loads its fixture, and emits the
data module. The Mojo test runner has no golden-file reader
(tests/tone_golden_data.mojo set this precedent).

Row selection:

- exec rows: the directories listed in EXEC_DIRS (W5.12 sections plus
  core-support rows), minus DEVIATION rows (hand-asserted in
  tests/test_w512_cobra_core.mojo, README D6) and minus rows whose
  fixture needs flag kinds that land with W5.10 (exec/simple/**:
  duration/stringSlice/stringArray/intSlice/stringToString).
- find rows: find/{find,nested,noopt,stripflags} (fixture implied by
  the directory name; the goldens carry no fixture field).
- One `test_COB_<id>_...` function per requirement ID in
  tests/test_w512_cobra_core.mojo runs every case its MANIFEST row pins
  (via w512_exec_cases_for / w512_find_cases_for).

Regenerate: python3 scripts/gen_w512_cobra_cases.py
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "cobra"

# W5.12 exec golden directories: §4.1-§4.6/§4.20 rows plus core-support
# rows (renderers COB-173/174/176, version COB-179/181/188/190,
# suggestions COB-220..224, help command COB-245..252, legacy/count
# validators COB-131..137, required flags COB-150/151) whose behaviour
# the W5.12 core implements; their formal ownership stays with
# W5.13/W5.14 (docs/decisions/w5-12-cobra-core.md).
EXEC_DIRS = [
    "version-template",
    "templates",
    "onlyvalid-suggest",
    "validators",
    "flaggroups-all-set-ok",
    "flaggroups-conflicting-groups-unused",
    "flaggroups-exclusive-not-satisfied",
    "flaggroups-exclusive-sorted-order",
    "flaggroups-multiple-exclusive-first-error",
    "flaggroups-multiple-one-required-first-error",
    "flaggroups-multiple-required-first-error",
    "flaggroups-no-flags",
    "flaggroups-one-required-not-satisfied",
    "flaggroups-one-required-sorted-order",
    "flaggroups-persistent-exclusive-fail",
    "flaggroups-persistent-one-required-exclusive-fail",
    "flaggroups-persistent-one-required-fail",
    "flaggroups-persistent-required-fail",
    "flaggroups-required-not-satisfied",
    "flaggroups-required-sorted-order",
    "flaggroups-subcmd-group-ignored-when-flag-missing",
    "flaggroups-subcmd-inherited-one-required",
    "flaggroups-subcmd-inherited-required",
    "flaggroups-subcmd-own-exclusive",
    "flaggroups-subcmd-own-group",
    "simple",
    "allowlist",
    "case-insensitive",
    "case-sensitive",
    "deprecated",
    "disable-flag-parsing",
    "empty-use",
    "errprefix",
    "flagerror",
    "groups-wrong",
    "groups-wrong-completion",
    "groups-wrong-help",
    "groups-wrong-nested",
    "help-topics",
    "hooks-traverse",
    "hooks",
    "minimal",
    "nested",
    "noopt",
    "plugin-empty-display",
    "plugin",
    "prefix",
    "required",
    "silence-usage",
    "silence",
    "sorting-disabled",
    "sorting",
    "suggest-disabled",
    "suggest-distance",
    "suggest-duplicate",
    "suggest",
    "traverse",
    "unicode",
    "unknownflag",
    "valid-args",
    "version-empty-name",
    "version-nonbool",
    "version-short-taken",
    "version-user-flag",
    "version",
]

# exec rows explicitly deferred to later waves (listed in the decision
# record): W5.15 completion engine, W5.13 validators/flag-groups,
# W5.14 templates, W5.10 value kinds (exec/simple via the fixture-kinds
# filter below).
EXCLUDE_FILES = {
    # W5.15 (COB-261/262/263): the completion command's creation logic
    # is implemented, but these rows execute/complete against the
    # default completion command's shell generators.
}

# find golden directories and the fixture each implies.
FIND_DIRS = {
    "find": "find",
    "nested": "nested",
    "noopt": "noopt",
    "stripflags": "stripflags",
}

AVAILABLE_KINDS = {
    "float64",
    "duration",
    "stringSlice",
    "stringArray",
    "intSlice",
    "stringToString",
    "bool",
    "count",
    "string",
    "int",
    "int8",
    "int16",
    "int32",
    "int64",
    "uint",
    "uint8",
    "uint16",
    "uint32",
    "uint64",
}

ZERO_DEFAULT = {
    "bool": "false",
    "count": "0",
    "string": "",
    "int": "0",
    "int8": "0",
    "int16": "0",
    "int32": "0",
    "int64": "0",
    "uint": "0",
    "uint8": "0",
    "uint16": "0",
    "uint32": "0",
    "uint64": "0",
    "float64": "0",
    "duration": "0s",
    "stringSlice": "",
    "stringArray": "",
    "intSlice": "",
    "stringToString": "",
}


def moj_str(s: str) -> str:
    out = ['"']
    for ch in s:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\t":
            out.append("\\t")
        elif ch == "\r":
            out.append("\\r")
        elif ord(ch) < 0x20:
            out.append(f"\\x{ord(ch):02x}")
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def read_golden(rel: str) -> str:
    """Read one golden file under tests/goldens/cobra, tracked blob first.

    Upstream records case-colliding paths (exec/suggest/typo_TIMES.json
    and exec/suggest/typo_timeS.json differ only in filename case), so a
    case-insensitive checkout materializes a single physical file for
    both and a plain open() would return the wrong content for one of
    them. Reading `git show :<path>` resolves each path to its exact
    indexed blob on any filesystem; untracked files fall back to disk.
    """
    path = GOLDEN / rel
    git_rel = path.relative_to(ROOT).as_posix()
    proc = subprocess.run(  # noqa: S603  # nosec B603 B607 - fixed git argv
        ["git", "show", ":" + git_rel],
        check=False,
        cwd=ROOT,
        capture_output=True,
    )
    if proc.returncode == 0:
        return proc.stdout.decode()
    return path.read_text()


def list_golden_dir(sub: str) -> list[str]:
    """List the golden .json paths directly under GOLDEN/<sub>.

    Paths are returned relative to GOLDEN (e.g. "exec/suggest/x.json").
    Tracked paths come from the git index (so case-colliding names are
    all enumerated); untracked on-disk files are merged in for goldens
    that have not been added yet.
    """
    seen: dict[str, None] = {}
    tracked_prefix = "tests/goldens/cobra/"
    proc = subprocess.run(  # noqa: S603  # nosec B603 B607 - fixed git argv
        ["git", "ls-files", "--", tracked_prefix + sub],
        check=False,
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if proc.returncode == 0:
        for line in proc.stdout.splitlines():
            if not line.startswith(tracked_prefix):
                continue
            rel = line[len(tracked_prefix) :]
            if rel.startswith(sub + "/") and rel.endswith(".json"):
                if "/" not in rel[len(sub) + 1 :]:
                    seen[rel] = None
    for path in (GOLDEN / sub).glob("*.json"):
        seen[(Path(sub) / path.name).as_posix()] = None
    return sorted(seen)


def load_manifest() -> dict[str, list[str]]:
    ids: dict[str, list[str]] = {}
    text = read_golden("MANIFEST.tsv")
    lines = text.split("\n")
    next(iter(lines))  # header
    for line in lines[1:]:
        parts = line.rstrip("\n").split("\t")
        if len(parts) >= 2:
            ids[parts[0]] = [p for p in parts[1].split(",") if p]
    return ids


COMMAND_KEYS = {
    "use",
    "short",
    "long",
    "example",
    "version",
    "deprecated",
    "display_name",
    "group_id",
    "help_command_group_id",
    "completion_command_group_id",
    "err_prefix",
    "flag_error_format",
    "runnable",
    "hooks",
    "hook_errors",
    "run_error",
    "hidden",
    "silence_errors",
    "silence_usage",
    "disable_flag_parsing",
    "disable_suggestions",
    "traverse_children",
    "suggestions_minimum_distance",
    "fparse_err_whitelist_unknown_flags",
    "args",
    "aliases",
    "suggest_for",
    "valid_args",
    "arg_aliases",
    "bash_completion_function",
    "groups",
    "help_template",
    "usage_template",
    "version_template",
    "flags",
    "flag_groups",
    "valid_args_function",
    "completion_options",
    "commands",
}

FLAG_KEYS = {
    "name",
    "shorthand",
    "type",
    "default",
    "usage",
    "persistent",
    "hidden",
    "deprecated",
    "shorthand_deprecated",
    "no_opt_def_val",
    "required",
    "completion",
    "filename_exts",
    "filename_any",
    "dirname",
}

CONFIG_KEYS = {
    "disable_command_sorting",
    "enable_case_insensitive",
    "enable_traverse_run_hooks",
    "enable_prefix_matching",
}

ARGS_KEYS = {"kind", "n", "min", "max", "rules", "all"}


def check_keys(where: str, got: set[str], allowed: set[str]) -> None:
    extra = got - allowed
    if extra:
        raise SystemExit(f"{where}: unsupported fixture keys {sorted(extra)}")


def flatten(cmd: dict, parent: int, out: list[dict]) -> None:
    check_keys(f"fixture command {cmd.get('use', '?')}", set(cmd), COMMAND_KEYS)
    node = dict(cmd)
    node["parent"] = parent
    node["_children"] = node.pop("commands", [])
    for fl in node.get("flags", []):
        check_keys(f"flag {fl.get('name', '?')}", set(fl), FLAG_KEYS)
    idx = len(out)
    out.append(node)
    for child in node["_children"]:
        flatten(child, idx, out)


def main() -> int:
    manifest = load_manifest()

    fixtures: dict[str, dict] = {}
    fixture_order: list[str] = []
    referenced: set[str] = set()

    def load_fixture(name: str) -> dict:
        referenced.add(name)
        if name not in fixtures:
            data = json.loads(read_golden("fixtures/" + name + ".json"))
            nodes: list[dict] = []
            flatten(data["root"], -1, nodes)
            for node in nodes:
                node.pop("_children")
            check_keys(
                f"fixture {name} config",
                set(data.get("config", {})),
                CONFIG_KEYS,
            )
            fixtures[name] = {
                "name": name,
                "config": data.get("config", {}),
                "nodes": nodes,
            }
            fixture_order.append(name)
        return fixtures[name]

    exec_cases: list[dict] = []
    find_cases: list[dict] = []
    skipped: list[tuple[str, str]] = []

    for d in EXEC_DIRS:
        for rel in list_golden_dir("exec/" + d):
            if rel in EXCLUDE_FILES:
                skipped.append((rel, "W5.15 completion engine"))
                continue
            row = manifest.get(rel, [])
            data = json.loads(read_golden(rel))
            load_fixture(data["fixture"])
            if "DEVIATION" in row:
                skipped.append((rel, "DEVIATION (hand-written fixed test)"))
                continue
            fx = fixtures[data["fixture"]]
            kinds = set()
            for node in fx["nodes"]:
                for fl in node.get("flags", []):
                    kinds.add(fl["type"])
            missing = kinds - AVAILABLE_KINDS
            if missing:
                skipped.append((rel, "W5.10 kinds: " + ",".join(sorted(missing))))
                continue
            if data.get("writers") != "set":
                # Default-writers rows run as subprocesses through
                # cmd/cobraproc (scripts/run_w512_process_goldens.py).
                skipped.append((rel, "default writers (subprocess harness)"))
                continue
            ids = [i for i in row if i.startswith("COB-")]
            exec_cases.append(
                {
                    "source": rel,
                    "fixture": data["fixture"],
                    "ids": ids,
                    "argv": data["argv"],
                    "out": data["out"],
                    "err": data["err"],
                    "error": data["error"],
                    "panic": data.get("panic"),
                    "command_path": data["command_path"],
                    "changed": data["changed_flags"],
                    "env": data.get("env", {}),
                },
            )

    for sub in sorted(p.name for p in (GOLDEN / "complete").iterdir() if p.is_dir()):
        for rel in list_golden_dir("complete/" + sub):
            row = manifest.get(rel, [])
            data = json.loads(read_golden(rel))
            load_fixture(data["fixture"])
            if "DEVIATION" in row:
                skipped.append((rel, "DEVIATION (hand-written fixed test)"))
                continue
            ids = [i for i in row if i.startswith("COB-")]
            exec_cases.append(
                {
                    "source": rel,
                    "fixture": data["fixture"],
                    "ids": ids,
                    "argv": data["argv"],
                    "out": data["out"],
                    "err": data["err"],
                    "error": data["error"],
                    "panic": data.get("panic"),
                    "command_path": data["command_path"],
                    "changed": data["changed_flags"],
                    "env": data.get("env", {}),
                },
            )

    for d, fx_name in FIND_DIRS.items():
        for rel in list_golden_dir("find/" + d):
            row = manifest.get(rel, [])
            data = json.loads(read_golden(rel))
            load_fixture(fx_name)
            if "DEVIATION" in row:
                skipped.append((rel, "DEVIATION (hand-written fixed test)"))
                continue
            ids = [i for i in row if i.startswith("COB-")]
            find_cases.append(
                {
                    "source": rel,
                    "fixture": fx_name,
                    "ids": ids,
                    "traverse": data["method"] == "traverse",
                    "argv": data["argv"],
                    "command_path": data["command_path"],
                    "args": data["args"],
                    "error": data["error"],
                },
            )

    # Fixtures referenced by any considered row (including DEVIATION
    # rows asserted by hand), sorted by name; cases store the fixture's
    # index into this list.
    used = sorted(referenced)
    fx_index = {n: i for i, n in enumerate(used)}

    by_req: dict[str, list[dict]] = {}
    for c in exec_cases + find_cases:
        for rid in c["ids"]:
            by_req.setdefault(rid, []).append(c)

    lines: list[str] = []
    w = lines.append
    w('"""GENERATED FILE — do not edit by hand.')
    w("")
    w("W5.12 cobra core golden cases, embedded as Mojo source because the")
    w("Mojo test runner has no golden-file reader (tests/tone_golden_data.mojo")
    w("set this precedent). Regenerate with")
    w("`python3 scripts/gen_w512_cobra_cases.py`.")
    w("")
    w("Sources: tests/goldens/cobra/{exec/<W5.12 dirs>, find/<find,nested,")
    w("noopt,stripflags>} — every row whose requirement IDs fall in W5.12's")
    w("sections (09 §4.1-§4.6, §4.20) or the core-support set, excluding")
    w("DEVIATION rows (hand-asserted in tests/test_w512_cobra_core.mojo,")
    w("README D6), default-writers rows (cmd/cobraproc subprocess harness)")
    w("and rows whose fixture needs W5.10 value kinds. Skipped rows are")
    w("listed in docs/decisions/w5-12-cobra-core.md.")
    w('"""')
    w("")
    w("from std.collections import List")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct FxFlag(Copyable, Movable):")
    w("    var name: String")
    w("    var short: String")
    w("    var kind: String")
    w("    var default: String")
    w("    var usage: String")
    w("    var no_opt: String")
    w("    var has_no_opt: Bool")
    w("    var persistent: Bool")
    w("    var hidden: Bool")
    w("    var deprecated: String")
    w("    var shorthand_deprecated: String")
    w("    var required: Bool")
    w("    var completion: String  # kind|directive|v1\\x1fv2")
    w("    var exts: List[String]")
    w("    var has_exts: Bool")
    w("    var dirname: Bool")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct FxArgsSpec(Copyable, Movable):")
    w(
        '    var kind: String  # "" unset | no_args | arbitrary | only_valid | no_duplicates | minimum | maximum | exact | range | match_all | exact_valid',
    )
    w("    var a: Int")
    w("    var b: Int")
    w("    var all: List[String]  # match_all members kind:a:b")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct FxNode(Copyable, Movable):")
    w("    var parent: Int  # -1 = root; nodes are in DFS preorder")
    w("    var use: String")
    w("    var short: String")
    w("    var long: String")
    w("    var example: String")
    w("    var version: String")
    w("    var deprecated: String")
    w("    var display_name: String")
    w("    var has_display: Bool")
    w("    var group_id: String")
    w("    var help_command_group_id: String")
    w("    var completion_command_group_id: String")
    w("    var err_prefix: String")
    w("    var flag_error_format: String")
    w("    var runnable: Bool")
    w("    var hooks: Bool")
    w("    var hook_err_slot: String")
    w("    var hook_err_message: String")
    w("    var run_error: String")
    w("    var hidden: Bool")
    w("    var silence_errors: Bool")
    w("    var silence_usage: Bool")
    w("    var disable_flag_parsing: Bool")
    w("    var disable_suggestions: Bool")
    w("    var traverse_children: Bool")
    w("    var suggestions_minimum_distance: Int")
    w("    var fparse_unknown: Bool")
    w("    var args: FxArgsSpec")
    w("    var aliases: List[String]")
    w("    var suggest_for: List[String]")
    w("    var valid_args: List[String]")
    w("    var arg_aliases: List[String]")
    w("    var groups_ids: List[String]")
    w("    var groups_titles: List[String]")
    w("    var flags: List[FxFlag]")
    w("    var flag_groups: List[String]")
    w("    var valid_args_fn: String")
    w("    var comp_opts: List[String]  # key=value")
    w('    var templates: List[String]  # help|usage|version, "" when unset')
    w("")
    w("")
    w("@fieldwise_init")
    w("struct FxConfig(Copyable, Movable):")
    w("    var prefix_matching: Bool")
    w("    var command_sorting: Bool")
    w("    var case_insensitive: Bool")
    w("    var traverse_run_hooks: Bool")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct Fixture(Copyable, Movable):")
    w("    var name: String")
    w("    var config: FxConfig")
    w("    var nodes: List[FxNode]")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct ChangedFlag(Copyable, Movable):")
    w("    var name: String")
    w("    var kind: String")
    w("    var value: String")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct ExecCase(Copyable, Movable):")
    w("    var source: String")
    w("    var fixture: Int")
    w("    var argv: List[String]")
    w("    var want_out: String")
    w("    var want_err: String")
    w("    var want_error: String")
    w("    var has_error: Bool")
    w("    var panic: String")
    w("    var want_path: String")
    w("    var has_path: Bool")
    w("    var changed: List[ChangedFlag]")
    w("    var ids: List[String]")
    w("    var env: List[String]  # KEY=VALUE")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct FindCase(Copyable, Movable):")
    w("    var source: String")
    w("    var fixture: Int")
    w("    var traverse: Bool")
    w("    var argv: List[String]")
    w("    var want_path: String")
    w("    var want_args: List[String]")
    w("    var want_error: String")
    w("    var has_error: Bool")
    w("    var ids: List[String]")
    w("")
    w("")

    def comp_tag(c: dict | None) -> str:
        if not c:
            return ""
        return f"{c['kind']}|{int(c.get('directive', 0))}|" + "\x1f".join(
            c.get("values", []),
        )

    def flag_line(fl: dict) -> str:
        kind = fl["type"]
        default = fl.get("default", ZERO_DEFAULT[kind])
        has_noopt = "no_opt_def_val" in fl
        noopt = fl["no_opt_def_val"] if has_noopt else ""
        return (
            f"FxFlag({moj_str(fl['name'])}, {moj_str(fl.get('shorthand', ''))}, "
            f"{moj_str(kind)}, {moj_str(default)}, {moj_str(fl.get('usage', ''))}, "
            f"{moj_str(noopt)}, {'True' if has_noopt else 'False'}, "
            f"{'True' if fl.get('persistent', False) else 'False'}, "
            f"{'True' if fl.get('hidden', False) else 'False'}, "
            f"{moj_str(fl.get('deprecated', ''))}, "
            f"{moj_str(fl.get('shorthand_deprecated', ''))}, "
            f"{'True' if fl.get('required', False) else 'False'}, "
            f"{moj_str(comp_tag(fl.get('completion')))}, "
            f"{list_str(fl.get('filename_exts', []))}, "
            f"{'True' if (fl.get('filename_exts') or fl.get('filename_any')) else 'False'}, "
            f"{'True' if fl.get('dirname', False) else 'False'})"
        )

    def args_line(spec: dict | None) -> str:
        if spec is None:
            return 'FxArgsSpec("", 0, 0, [])'
        check_keys(f"args spec {spec.get('kind')}", set(spec), ARGS_KEYS)
        kind = spec["kind"]
        simple = ("no_args", "arbitrary", "only_valid", "no_duplicates", "match_all")
        if kind not in simple and not any(k in spec for k in ("n", "min", "max")):
            raise SystemExit(f"args spec kind not modeled: {spec}")
        a = spec.get("n", spec.get("min", 0))
        b = spec.get("max", 0)
        members = []
        for m in spec.get("all", []):
            ma = m.get("n", m.get("min", 0))
            members.append(f"{m['kind']}:{int(ma)}:{int(m.get('max', 0))}")
        mem = "[" + ", ".join(moj_str(x) for x in members) + "]"
        return f"FxArgsSpec({moj_str(kind)}, {int(a)}, {int(b)}, {mem})"

    def list_str(items: list[str]) -> str:
        return "[" + ", ".join(moj_str(x) for x in items) + "]"

    def node_line(node: dict) -> list[str]:
        hook_err = node.get("hook_errors", {})
        if len(hook_err) > 1:
            raise SystemExit(f"multiple hook_errors not modeled: {hook_err}")
        hook_slot = next(iter(hook_err), "")
        hook_msg = hook_err.get(hook_slot, "")
        groups = node.get("groups", [])
        out = []
        out.append("FxNode(")
        out.append(f"    {int(node['parent'])},")
        out.append(f"    {moj_str(node.get('use', ''))},")
        out.append(f"    {moj_str(node.get('short', ''))},")
        out.append(f"    {moj_str(node.get('long', ''))},")
        out.append(f"    {moj_str(node.get('example', ''))},")
        out.append(f"    {moj_str(node.get('version', ''))},")
        out.append(f"    {moj_str(node.get('deprecated', ''))},")
        out.append(f"    {moj_str(node.get('display_name', ''))},")
        out.append(f"    {'True' if 'display_name' in node else 'False'},")
        out.append(f"    {moj_str(node.get('group_id', ''))},")
        out.append(f"    {moj_str(node.get('help_command_group_id', ''))},")
        out.append(f"    {moj_str(node.get('completion_command_group_id', ''))},")
        out.append(f"    {moj_str(node.get('err_prefix', ''))},")
        out.append(f"    {moj_str(node.get('flag_error_format', ''))},")
        out.append(f"    {'True' if node.get('runnable', False) else 'False'},")
        out.append(f"    {'True' if node.get('hooks', False) else 'False'},")
        out.append(f"    {moj_str(hook_slot)},")
        out.append(f"    {moj_str(hook_msg)},")
        out.append(f"    {moj_str(node.get('run_error', ''))},")
        out.append(f"    {'True' if node.get('hidden', False) else 'False'},")
        out.append(f"    {'True' if node.get('silence_errors', False) else 'False'},")
        out.append(f"    {'True' if node.get('silence_usage', False) else 'False'},")
        out.append(
            f"    {'True' if node.get('disable_flag_parsing', False) else 'False'},",
        )
        out.append(
            f"    {'True' if node.get('disable_suggestions', False) else 'False'},",
        )
        out.append(
            f"    {'True' if node.get('traverse_children', False) else 'False'},",
        )
        out.append(f"    {int(node.get('suggestions_minimum_distance', 0))},")
        out.append(
            f"    {'True' if node.get('fparse_err_whitelist_unknown_flags', False) else 'False'},",
        )
        out.append(f"    {args_line(node.get('args'))},")
        out.append(f"    {list_str(node.get('aliases', []))},")
        out.append(f"    {list_str(node.get('suggest_for', []))},")
        out.append(f"    {list_str(node.get('valid_args', []))},")
        out.append(f"    {list_str(node.get('arg_aliases', []))},")
        out.append(f"    {list_str([g['id'] for g in groups])},")
        out.append(f"    {list_str([g['title'] for g in groups])},")
        fls = [flag_line(fl) for fl in node.get("flags", [])]
        joined = ",\n        ".join(fls) if fls else ""
        out.append(f"    [{joined}],")
        fgs = [
            g["kind"] + "|" + " ".join(g["flags"]) for g in node.get("flag_groups", [])
        ]
        out.append(f"    {list_str(fgs)},")
        tpls = [
            node.get("help_template", ""),
            node.get("usage_template", ""),
            node.get("version_template", ""),
        ]
        opts = node.get("completion_options", {})
        copts = [f"{k}={int(v)}" for k, v in sorted(opts.items())]
        out.append(f"    {moj_str(comp_tag(node.get('valid_args_function')))},")
        out.append(f"    {list_str(copts)},")
        out.append(f"    {list_str(tpls)},")
        out.append(")")
        return out

    w("def w512_fixtures() -> List[Fixture]:")
    w("    var out = List[Fixture]()")
    for name in used:
        fx = fixtures[name]
        cfg = fx["config"]
        w("    out.append(")
        w(f"        Fixture({moj_str(name)},")
        w(
            f"            FxConfig("
            f"{'True' if cfg.get('enable_prefix_matching', False) else 'False'}, "
            f"{'False' if cfg.get('disable_command_sorting', False) else 'True'}, "
            f"{'True' if cfg.get('enable_case_insensitive', False) else 'False'}, "
            f"{'True' if cfg.get('enable_traverse_run_hooks', False) else 'False'}"
            f"),",
        )
        w("            [")
        for node in fx["nodes"]:
            for ln in node_line(node):
                w("                " + ln)
            w("                ,")
        w("            ],")
        w("        )")
        w("    )")
    w("    return out^")
    w("")
    w("")

    w("def w512_exec_cases() -> List[ExecCase]:")
    w("    var out = List[ExecCase]()")
    for c in exec_cases:
        changed = ", ".join(
            f"ChangedFlag({moj_str(f['name'])}, {moj_str(f['type'])}, "
            f"{moj_str(f['value'])})"
            for f in c["changed"]
        )
        w("    out.append(")
        w("        ExecCase(")
        w(f"            {moj_str(c['source'])},")
        w(f"            {fx_index[c['fixture']]},")
        w(f"            {list_str(c['argv'])},")
        w(f"            {moj_str(c['out'])},")
        w(f"            {moj_str(c['err'])},")
        w(f"            {moj_str(c['error'] or '')},")
        w(f"            {'True' if c['error'] is not None else 'False'},")
        w(f"            {moj_str(c['panic'] or '')},")
        w(f"            {moj_str(c['command_path'] or '')},")
        w(f"            {'True' if c['command_path'] is not None else 'False'},")
        w(f"            [{changed}],")
        w(f"            {list_str(c['ids'])},")
        w(f"            {list_str([f'{k}={v}' for k, v in sorted(c['env'].items())])},")
        w("        )")
        w("    )")
    w("    return out^")
    w("")
    w("")
    w("def w512_find_cases() -> List[FindCase]:")
    w("    var out = List[FindCase]()")
    for c in find_cases:
        w("    out.append(")
        w("        FindCase(")
        w(f"            {moj_str(c['source'])},")
        w(f"            {fx_index[c['fixture']]},")
        w(f"            {'True' if c['traverse'] else 'False'},")
        w(f"            {list_str(c['argv'])},")
        w(f"            {moj_str(c['command_path'])},")
        w(f"            {list_str(c['args'])},")
        w(f"            {moj_str(c['error'] or '')},")
        w(f"            {'True' if c['error'] is not None else 'False'},")
        w(f"            {list_str(c['ids'])},")
        w("        )")
        w("    )")
    w("    return out^")
    w("")
    w("")
    w("def w512_exec_cases_for(req: String) -> List[ExecCase]:")
    w('    """Exec cases whose MANIFEST row names `req` (resolved at')
    w('    generation time from the exact source paths; no file IO here)."""')
    w("    var all = w512_exec_cases()")
    w("    var out = List[ExecCase]()")
    w("    # (req, exact case source paths), generated:")
    exec_reqs = sorted(
        {rid for c in exec_cases for rid in c["ids"]},
    )
    for rid in exec_reqs:
        w(f"    if req == {moj_str(rid)}:")
        w("        for c in all:")
        srcs = [
            c["source"]
            for c in by_req[rid]
            if "argv" in c and c["source"].startswith("exec/")
        ]
        conds = [f"c.source == {moj_str(s)}" for s in srcs]
        if not conds:
            w("            pass")
        else:
            w("            if (")
            for j, cond in enumerate(conds):
                tail = " or" if j < len(conds) - 1 else ""
                w(f"                {cond}{tail}")
            w("            ):")
            w("                out.append(c.copy())")
    w("    return out^")
    w("")
    w("")
    w("def w512_find_cases_for(req: String) -> List[FindCase]:")
    w('    """Find cases whose MANIFEST row names `req`."""')
    w("    var all = w512_find_cases()")
    w("    var out = List[FindCase]()")
    w("    # (req, exact case source paths), generated:")
    find_reqs = sorted(
        {rid for c in find_cases for rid in c["ids"]},
    )
    for rid in find_reqs:
        w(f"    if req == {moj_str(rid)}:")
        w("        for c in all:")
        srcs = [c["source"] for c in by_req[rid] if c["source"].startswith("find/")]
        conds = [f"c.source == {moj_str(s)}" for s in srcs]
        if not conds:
            w("            pass")
        else:
            w("            if (")
            for j, cond in enumerate(conds):
                tail = " or" if j < len(conds) - 1 else ""
                w(f"                {cond}{tail}")
            w("            ):")
            w("                out.append(c.copy())")
    w("    return out^")

    out_path = ROOT / "tests" / "w512_cobra_data.mojo"
    out_path.write_text("\n".join(lines) + "\n")

    print(f"generated {out_path}")
    print(
        f"fixtures: {len(used)}  exec cases: {len(exec_cases)}  find cases: {len(find_cases)}",
    )
    reqs = sorted(by_req)
    print(f"requirement IDs with runnable rows: {len(reqs)}")
    print("  " + " ".join(reqs))
    if skipped:
        print("rows skipped (hand-written/subprocess/deferred):")
        for rel, why in skipped:
            print(f"  {rel}: {why}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
