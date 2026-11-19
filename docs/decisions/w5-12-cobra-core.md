# W5.12 — cobra core (decision record)

Task W5.12 (issue #63, bead `tui-nokx`, source anchor `tui-pmm`): the
`tui.cobra` command-tree core — command fields, tree structure and
naming, execute entry points, the finder (`strip_flags` /
`args_minus_first_x` / `find` / `traverse`, fixed for README D12), the
run chain, and local/persistent/inherited flags (09-cobra §4.1-§4.6,
§4.20; COB-001..006, 020..039, 040..051, 060..075, 080..096,
100..118, 410..417). Builds on the W5.8/W5.9 pflag layers; W5.13
(remaining validators, required-flag/flag-group machinery, formal
suggestion tests), W5.14 (help/usage/version rendering formalities and
the template engine), W5.15 (completion) and W5.17 (doc generators)
build on this module.

## Layers landed

- `src/cobra/support.mojo` — writers (`Sink` closed kinds with shared
  buffer cells), input sources, `Context` (string-keyed values + cancel
  token), `CobraError` (closed `ErrorKind`, byte-exact messages),
  `Group`, `CompletionOptions`, the annotation-key constants (COB-004),
  and the string helpers (`rpad` code-point padding COB-037,
  `trim_right_space`, `first_word` COB-021, ASCII `equal_fold`,
  `cp_length`).
- `src/cobra/args.mojo` — the positional-args rule data (`ArgsRule`,
  COB-130/131 support) plus `valid_arg_value` (COB-003).
- `src/cobra/tree.mojo` — the arena tree: `Command[S]` builder fields
  (COB-001/002), add/remove/reset/commands (COB-020..027), naming and
  predicates (COB-021, 028..038), `debug_flags` (COB-039), execute
  entry points and the ExecuteC sequence (COB-040..051), the finder
  (COB-060..075), the run chain (COB-080..096), flag sets and merging
  (COB-100..118), the default help/usage/version renderers as support
  for this wave's pinned outputs (COB-173/174/179/190 support), the
  legacy/count validators and `SuggestionsFor`/`find_suggestions`
  (COB-131/133/150/220..224 support), and the default `help` /
  `completion` / `__complete` commands in creation-only form (COB-042
  steps 3/5/6; the completion engines raise until W5.15).
- `src/cobra/__init__.mojo` — re-exports.
- `scripts/gen_w512_cobra_cases.py` → `tests/w512_cobra_data.mojo`
  (GENERATED, regeneration byte-identical): 41 fixtures and 150 exec +
  49 find golden rows as data, one `test_COB_<id>_*` function per
  requirement ID running the rows its MANIFEST entry pins.
- `tests/test_w512_cobra_core.mojo` — 106 tests: the generated corpus
  plus hand-written tests for every ID without a runnable golden and
  for the DEVIATION rows (README D6).
- `cmd/cobraproc/main.mojo` + `scripts/run_w512_process_goldens.py` —
  the subprocess harness for the default-writers golden
  (`exec/deprecated/deprecated_cmd_default_writers.json`) and the
  COB-416 process-argv fallback, wired into `scripts/test.sh`.

## Requirement coverage

All 98 W5.12 IDs are covered by `tests/test_w512_cobra_core.mojo`
(106 test functions; the full repo suite is 19 files, 354 tests, green,
plus the charmtone/pflag/cobra golden checks):

- 73 IDs carry generated golden rows (150 exec rows with byte-exact
  out/err/error/command_path/changed_flags, 49 find rows with
  command_path/args/error).
- The remaining IDs are hand-written: COB-001/002/004 (fields,
  update-name, annotation constants), COB-020/022/023/025/026/027 (tree
  mutation), COB-028 (`man_hidden_runs` needs W5.10 kinds), COB-029/
  035/036/038/039 (predicates, paddings, called_as, debug), COB-040/
  041/043/045/046/049 (entry points, set_args, re-execution),
  COB-051/061/067/068 (nil command, args_minus_first_x, same-name
  children, empty args), COB-081/082/086/096 (flag-error fn, hooks,
  initializers, context), COB-100/102/105/108/113/114/117 (set
  construction, local flags, lookup order, shorthand conflict,
  normalization, reset, global set), COB-111 (`version_no_version`
  needs W5.10 kinds), COB-410..416 (design requirements).
- COB-417 (Windows mousetrap) is a documented MAY, deferred until
  Windows is a target — no test, per the spec.

## Deviations from upstream goldens (D6/D12)

The goldens tree is the upstream record, verified blob-for-blob
byte-identical to bristol-ventures `dbb1e62` (940 files; the W5.9
commit needed no fix). Upstream records both
`exec/suggest/typo_TIMES.json` (argv `["TIMES"]`) and
`exec/suggest/typo_timeS.json` (argv `["timeS"]`), which differ only
in filename case: a case-insensitive checkout materializes one
physical file for both, which is why the pair looks like a transcript
error on macOS. The generator therefore enumerates and reads goldens
through the git index (`git show :<path>` in
`scripts/gen_w512_cobra_cases.py`), which resolves both case-variant
blobs deterministically on any filesystem; the working tree keeps both
files tracked (on macOS one path perpetually shows as modified — that
is filesystem noise, never stage it). DEVIATION rows are skipped by the
generator and asserted by hand:

- **D12 (COB-060/075)** — `find/noopt/find_01+02` and
  `exec/noopt/short_noopt_then_word{,_x}`: the finder consumes the next
  word after a short flag with a no-value default when the flag is not
  bool-like and the word does not start with `-` (FLG-103 parity), so
  `root -c sub` stays on root with `color=sub`; upstream resolved to
  `root sub` with `color=always`. Bool-like flags (`-q sub`) never
  consume (COB-060 goldens pass unchanged).
- **COB-075 known-failure fix** — `exec/unknownflag/known_failure.json`:
  an unknown long flag never consumes a flag-like next word (the parser
  rejects the flag before consuming anything), so
  `--unknown --namespace foo child --bar` reports
  `unknown flag: --unknown` instead of upstream's
  `unknown command "foo"` — the fix the MANIFEST row demands ("the port
  must report unknown flag: --unknown"). Consuming a *plain* next word
  after an unknown long flag stays upstream-identical
  (`find/nested/find_10` pins `unknown command "child"`, and
  `exec/version/version_before_sub` keeps the root-version quirk).
  Note: 09-cobra COB-075's body also says the known failure "MUST
  reproduce as a failing (skipped) case", which contradicts the
  MANIFEST note; recorded in `docs/spec-corrections.md` (pending).
- **COB-179** — `version-empty-name/version` +
  `plugin-empty-display/version`: the renderer side is followed
  (leading space `" version 1.0.0"`), per COB-179's "the port follows
  the renderer".
- **COB-221** — `suggest-duplicate/dup`: duplicate suggestions are kept
  (the quirk; `times` three times).
- **COB-037** — `unicode/help`: byte maxima with code-point padding
  kept (asserted byte-exact by hand).

## Deferred golden rows (never faked)

- `exec/simple/**` (19 rows) — the fixture needs W5.10 value kinds
  (duration, stringSlice, stringArray, intSlice, stringToString). The
  IDs that only these rows pin are hand-covered: COB-028, COB-045,
  COB-049, COB-065 (also via `exec/nested`), COB-068, COB-083 (also via
  `exec/required`), COB-111, COB-132 (§4.7, W5.13 formal).
- `exec/minimal/completion_*` (2 rows) — W5.15 completion engine.
- `exec/validators/**` (26), `exec/flaggroups-*/**` (21),
  `exec/onlyvalid-suggest/**` (3) — W5.13.
- `exec/templates/**` (3), `exec/version-template/**` (2) — W5.14.
- `exec/complete*/**`, `exec/complete/**` — W5.15.
- `exec/groups/**`, `exec/groups-all-grouped/**`,
  `exec/groups-ungrouped-help/**`, `help/**`, `usage/**`, `misc/**`,
  `scripts/**`, `docs/**` — W5.14/15/17 (the W5.12-relevant
  `groups-wrong*/**` rows *are* run).
- `exec/deprecated/deprecated_cmd_default_writers.json` — run as a
  subprocess through `cmd/cobraproc` (default writers cannot be
  captured in-process).

## Core-support rows for later-wave IDs

Rows whose behaviour the W5.12 core implements but whose formal
ownership stays with later waves (run by the generated corpus, marked
"support" in the test file): COB-131/133/137 (validators §4.7 → W5.13),
COB-150 (required flags §4.8 → W5.13), COB-173/174/176/177/189
(default renderers §4.9 → W5.14), COB-179/181/188/190 (version
rendering §4.9 → W5.14), COB-204 (err prefix §4.10 → W5.14),
COB-220..224 (suggestions §4.11 → W5.13), COB-245..248/251/252 (help
command §4.13 → W5.14).

## Toolchain adaptations found this wave (Mojo 1.2.0)

1. **Closure captures corrupt across generic instantiation** (W0.2
   hazard, sharpened): a `@__parameter` closure defined inside a
   generic-struct method and inlined into *another* generic method
   (`FlagSet.visit_all[cb]`) read garbage for captured
   `ArcPointer`/`Optional` locals — intermittent by call site, fatal at
   runtime. `local_flags`/`inherited_flags`/
   `local_non_persistent_flags`/`_debug_flags_walk` therefore walk plain
   `flags()` lists (returned by value) instead of `visit_all` closures;
   the W5.12 test helpers do the same.
2. **Generic-struct methods are only semantically checked when the
   struct is instantiated** — most of this wave's src bugs (bad
   `visit_all` arity, `String.length`, unqualified string slicing,
   `List[str](...)` construction, missing `raises`, non-copyable
   `Optional` field reads) only surfaced once `CommandTree[NoState]`
   was instantiated by the test. The lesson is recorded for W5.13+:
   always compile a throwaway instantiation while writing generic
   library code.
3. `List.__getitem__` slices produce `Span`, not `List` — the tree uses
   a `_tail` helper (and an inline loop for `argv()`, which is a Span).
4. String indexing/slicing must be qualified (`s[byte=a:b]` /
   `s[codepoint=i]`); plain `s[a:b]` does not compile.
5. `def` arguments are borrowed: `Context`/`ArgsRule`/
   `ParseErrorsAllowlist` values need explicit `.copy()` when stored
   into `Optional` fields.
6. `UnsafePointer[UInt8]` parameters cannot infer `origin`; the write
   path uses the same `_BytePtr = Pointer[mut=True, UInt8,
   MutUntrackedOrigin]` shape as pflag's `write_stderr`.

## Verification

- `pixi run test` (scripts/test.sh): 19 test files, 354 tests green —
  including the 106 W5.12 tests — plus charmtone (3 formats), pflag
  process goldens (8 files) and the new cobra process goldens (2 modes)
  compared byte for byte.
- `python3 scripts/gen_w512_cobra_cases.py` regenerates
  `tests/w512_cobra_data.mojo` byte-identically.
- The goldens tree under `tests/goldens/cobra` verified blob-for-blob
  byte-identical to bristol-ventures `dbb1e62` (940 files, including
  the case-colliding `typo_TIMES.json`/`typo_timeS.json` pair — see
  above).
