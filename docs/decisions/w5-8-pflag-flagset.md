# W5.8 — pflag FlagSet core (decision record)

Task W5.8 (issue #59, bead tui-r9y): `tui.pflag` FlagSet construction,
defining, lookup, normalization, ordering, merging, and the shared
`Binding[T]` model (10-pflag §4.1-§4.5, §4.24; README D15).
Scope boundaries and the toolchain adaptations that shaped the code are
recorded here for the later waves (W5.9-W5.11) that build on this module.

## Layers landed

- `src/binding.mojo` — `Binding[T]`, the D15 shared mutable cell. One
  definition only: huh forms (W5.5) import this same type, they must not
  re-define it. `ArcPointer[T]` storage: copies alias, the cell dies with
  the last handle.
- `src/pflag/values.mojo` — the `Value` trait, `Kind` markers, Go-parity
  base-0 integer parsing, minimal `%q` quoting, the closed `FlagValue`
  `Variant` and the value structs for the kinds whose native types exist
  today (bool, count, string, int, int8..int64, uint, uint8..uint64).
- `src/pflag/flagset.mojo` — `Flag`, `FlagSet`, `FlagError` (exact upstream
  message text), configuration, definition (`add[K]`/`add_var[K]` plus
  generated-thin named wrappers, FLG-285), lookup/set/changed/annotations/
  marking, normalization, ordering/visiting/merging, and unwrapped
  `flag_usages()` (`FlagUsagesWrapped(0)`; FLG-006 only).
- `tests/test_w58_pflag_flagset.mojo` — one test per requirement ID,
  expectations ported from `tests/goldens/pflag/**` (sources listed in the
  file header).

## Toolchain adaptations (Mojo 1.2.0)

1. **Function values cannot be struct fields.** Callable values exist only
   as compile-time parameters, so the spec's `NormalizeFn`/`UsageFn`
   fields and the `AnyValue` vtable (§3.2) are not representable. The
   normalizer is therefore the closed `NormalizerKind` enum covering every
   normalizer the goldens use (`identity | word_sep_dot | alias_old_valid
   | alias_dir_src`, per `fixtures/format.json`), only the default usage
   printer exists, and custom `Value` types cannot enter `FlagValue` yet.
   Affected requirements are deferred, not silently dropped: FLG-029
   (`var` on a custom Value), FLG-032 (`func`/`bool_func` definers, which
   are callback-only values), and the `AnyValue.wrap` half of FLG-281 all
   land with W5.10 (§4.13) once the toolchain grows storable callables or
   the vtable is hand-written around them. `set_normalize_func` taking an
   arbitrary function returns with that same fix.

2. **Pointer-shaped payloads across generic boundaries.** The W0.2 spike
   (docs/decisions/w0-2-commands-callbacks-threads.md) showed that values
   whose fields own heap data (e.g. `String`) can be silently corrupted
   when moved across a generic-function instantiation boundary, while
   pointer-only payloads survive. Everything that crosses a generic
   boundary in this package is therefore pointer-shaped: `Binding[T]` is
   one `ArcPointer` word, value structs hold only `Binding` cells, and
   flags are `FlagRef = ArcPointer[Flag]` (FLG-282: `lookup` returns the
   shared handle, so the Go `Lookup(n).NoOptDefVal = "x"` idiom works).

3. **stderr writes go through `writev(2)`.** The obvious
   `external_call["write", ...]` fails to lower — the stdlib already
   declares that extern with a conflicting signature. `write_stderr`
   copies into a stack iovec and calls `writev(2)` on fd 2 instead.

4. **String byte-slicing is a codepoint-boundary trap.** `String(s[byte=i
   : i+1])` asserts at runtime when the slice ends inside a multibyte
   rune. The `%q` helper passes valid UTF-8 sequences through whole
   (`_utf8_seq_len`) and quotes invalid bytes as `\xNN`; byte scans
   (`_find_marker`, `unquote_usage`) read `unsafe_ptr` instead of
   slicing. `String(UInt8)` also formats as a decimal number, not a
   character — quote characters are built with `chr(Int(...))`.

5. **Float values are deferred, not approximated.** Go formats float
   defaults with `strconv.FormatFloat(x, 'g', -1, bits)` (FLG-275); Mojo's
   float-to-string disagrees (e.g. `100.0`), so a W5.8 `FloatValue` would
   produce silently wrong `DefValue` text. Both float members raise until
   the shared gocompat formatter lands with W5.10. Same reasoning keeps
   the gocompat-dependent kinds (duration, ip, bytes, time, slices, maps)
   out of the W5.8 `FlagValue` union.

6. **`Optional` truthiness is "has a value".** `assert_true(err)` is true
   when an error is present; tests compare explicitly (`err == None`).
   `set`/`mark_*` return `Optional[FlagError]` (FLG-284); definition-time
   errors raise after writing the upstream text to `output()` (FLG-283).

## Deviations from upstream goldens (D6)

The goldens tree is kept verbatim as the upstream record; tests for
DEVIATION rows assert the fixed expectation instead (per
tests/goldens/README.md and D6):

- **FLG-026** — every definition check runs before the set is mutated, so
  a failed definition leaves the set unchanged (upstream registers the
  long name before the shorthand check panics). Affects
  `errors/shorthand_collision.json`, `errors/shorthand_multibyte.json`,
  `errors/shorthand_too_long.json`, and `errors/add_flag_set_collision.json`
  (upstream's `final_flags` keep the colliding `vee`; the port drops it).
- **FLG-055** — `args_len_at_dash` resets to -1 at every parse entry
  (`begin_parse`, the bookkeeping W5.9's parser calls), instead of keeping
  a stale value from an earlier `--` parse
  (`deviations/args_len_at_dash_not_reset.json`).
- **FLG-064** — `set_normalize_func` refuses a rename that would merge
  two flags into one name (`<set> flag redefined: <name>`), where upstream
  silently keeps one of them chosen by map iteration order. The check
  runs before anything changes, so a failed install also leaves the
  previously installed normalizer in place.

## Spec corrections recorded

- **FLG-047/FLG-075** (docs/spec-corrections.md): the spec says
  `n_flag()` is "the number of distinct flags set", but
  `scenarios/shared_flags_add_flag_set.json` shows a shared parent flag
  with `changed: true` while the parent's `visit_order` (its actual map)
  is empty — `NFlag()` is per-set. Decision: spec error — follow the
  golden; `n_flag()` returns `len(self._actual)`.

## Notes for the next waves

- `begin_parse()` is the parse-entry bookkeeping W5.9's `parse`/`parse_all`
  call (FLG-009/FLG-055/FLG-080); `args`/`arg`/`n_arg`/
  `args_len_at_dash` accessors are ready for it.
- `flag_usages_wrapped(cols)` raises for `cols != 0` until W5.11 (FLG-246,
  FLG-251); `unquote_usage`/`_default_is_zero_value` cover this wave's
  kinds and extend with the W5.10 kinds.
- The fuzz/ goldens (FLG-080..120) port with the W5.9 parser; the
  per-kind value tables (FLG-170..235) with W5.10.
- W5.10 owns the shared `gocompat` module (§3.8, FLG-270..276): when its
  full `%q` lands, replace the minimal quoting in `values.mojo` rather
  than growing it.
- Local checkout note (not committed): `tests/goldens/cobra/exec/suggest/`
  holds both `typo_timeS.json` and `typo_TIMES.json`, which collide on a
  case-insensitive APFS checkout; `git status` permanently shows one of
  them modified. Linux (RWX CI) is authoritative; never stage that path
  from macOS.
