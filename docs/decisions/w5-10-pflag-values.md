# W5.10 — pflag value kinds, typed getters, gocompat (decisions)

Task W5.10 (issue #61, work breakdown `08-work-breakdown.md`): the `Value`
trait surface and every built-in value kind, the typed getters, and the
shared Go-compatibility module. Spec: `10-pflag.md` §4.13-§4.20, §4.23
(upstream pin `spf13/pflag@d77ebfa`).

## What landed

- **`tui.gocompat`** (§3.8, FLG-270..FLG-276): `quote`, `strconv`
  (`go_parse_int/uint`, `go_atoi`, `go_parse_bool`, `go_parse_float`,
  `NumError` text), `floats` (`format_float_g_shortest`, `format_float_f6`),
  `duration` (`parse_duration`, `duration_string`), `gotime` (layout
  parsing, RFC3339Nano), `csv` (reader/writer with Go's error text and
  line/column numbering, including the `\r\n` → `\n` normalisation inside
  quoted fields), `net` (`parse_ip`, `parse_cidr`, formatting), `hexb64`.
  All byte-exact against `tests/goldens/pflag/gocompat/*.json`, driven by
  `tests/test_w510_pflag_gocompat.mojo` (15 suites).
- **Every gocompat-dependent value kind** in `src/pflag/values.mojo`:
  `FloatValue` completes through `go_parse_float` /
  `format_float_g_shortest` (FLG-174), plus duration, ip, ipMask, ipNet,
  bytesHex, bytesBase64, time (FLG-177..FLG-190), the twelve slice kinds
  (FLG-201..FLG-212) and the three map kinds (FLG-220..FLG-227). Slice
  `set` respects the `changed` flag (first success replaces the default,
  later ones append — FLG-200/221/224); `append`/`replace`/`get_slice`
  follow `SliceValue` (FLG-161/212/231).
- **Typed getters** (§4.20, FLG-230..FLG-235): `FlagSet.get[K: Kind]`
  stays generic over the `Kind` markers (FLG-285), with named wrappers
  for every valued kind. `errors/getters.json` ports as
  `test_FLG_230_233_235_192_typed_getters`.
- **Golden data pipeline** (`tools/pflag/gen_golden_data.py`): every
  `values/<kind>.json` table is regenerated into
  `tests/pflag_values_data.mojo` with strings hex-transported (byte-exact,
  including invalid UTF-8); the generator self-validates row shapes.

## Design decisions

1. **Getters convert `string()` back (FLG-231).** Upstream's
   `FlagSet.getFlagType` re-parses `flag.Value.String()` through each
   kind's `*Conv` function ("to enforce flag immutability"), so the typed
   getters are a *round-trip*, not a read of stored state. For every
   built-in except the float slices that round-trip is lossless, so
   `Kind.current` reading the stored cell is equivalent — except
   `stringSlice`/`stringArray`, whose csv round-trip is observable:
   `current` strips the brackets and re-reads one csv record, which (a)
   makes a stored single empty element read back as the empty list
   (`--sa=` → `[]`, FLG-231's documented exception) and (b) normalises a
   raw-appended `"a\r\nb"` element to `"a\nb"` exactly as Go's
   `readAsCSV` does on the re-read.
2. **FLG-232 (Deviation): float-slice getters return the stored values
   exactly.** Upstream converts through `%f` (6 decimals) and loses every
   digit past the sixth (`1e-7` reads back as `0`,
   `deviations/float{32,64}_slice_getter_lossy.json`). The port keeps the
   stored `List[Scalar[dt]]`; `render` formats with
   `format_float_g_shortest`. The goldens tree stays verbatim (D16), so
   `gen_golden_data.py` recomputes the getter cells for
   `float32Slice`/`float64Slice` from the row inputs — the same state
   machine as `kindcases.go` (`Set` honours `changed`, `Append`/`Replace`
   don't) — and self-checks: element counts against the golden getter on
   every row, byte equality wherever upstream's round-trip was lossless
   (16 rows per kind).
3. **`func`/`boolfunc` stay excluded** (W5.8 adaptation #1): storable
   callables do not exist on Mojo 1.2, so the two callback kinds have no
   `Native` type, no `FlagValue` member and no getter; their golden
   tables are skipped (`BLOCKED_KINDS` in the generator). Custom `Value`
   types / `AnyValue.wrap` (§4.13) are deferred with them — struct fields
   cannot hold trait values on this toolchain.
4. **IsPrint trim** (`gocompat/quote.mojo`): the full Unicode category
   tables are trimmed to the systematic non-printable classes (Cc, Cf,
   Zs except U+0020, Zl, Zp, Co, noncharacters) plus every non-printable
   codepoint the committed goldens pin; unassigned (Cn) codepoints
   outside those classes are treated as printable (the goldens pin only
   noncharacters there, and the tag range is Cf).
5. **`%f` rendering** (float slices, FLG-207): `string()` and
   `get_slice` render elements with `format_float_f6` (upstream
   `fmt.Sprintf("%f", d)`), while the getters render shortest-`g`
   (decision 2) — the two differ by design.

## Deviations from upstream goldens (D6)

- **FLG-232** — float32/float64 slice getters return the stored values
  exactly, where upstream round-trips through `%f` and truncates past the
  sixth decimal (see decision 2; the data tables assert the fixed
  expectation, the goldens tree keeps upstream's record).
- **FLG-225** — `stringToInt`/`stringToInt64` render multiple keys in
  sorted order (upstream order is Go map iteration order, i.e. random);
  the golden generator itself sorts when a map holds more than one key,
  so the committed tables already carry the fixed expectation.

## Spec corrections recorded (docs/spec-corrections.md)

- **FLG-201**: the csv error text is `bare " in non-quoted-field` —
  spec error, follow the golden (the golden is what Go's `encoding/csv`
  prints; the port matches it byte for byte via `gocompat/csv.mojo`).
- **FLG-231/FLG-234**: getters on an empty-default `ipMask`/`ipNet` fail
  with the conv error (`net.IPv4Mask().String()` is empty / the nil
  network stringifies to `<nil>`), rather than returning a zero value —
  spec error, follow the golden (the `#E:` rows in the defaults tables).

## Notes for the next waves

- W5.11 (usage formatting, process-global set) picks up
  `flag_usages_wrapped(cols)` for `cols != 0` (FLG-246/251) and the
  `global_*` process goldens; `unquote_usage`/`_default_is_zero_value`
  already cover the W5.10 kinds.
- The `usage/` goldens directory is W5.11's; this wave only asserts the
  `usage_line` cells embedded in the `values/*.json` defaults tables.
- `tests/pflag_values_data.mojo` and `tests/pflag_gocompat_data.mojo`
  are generator output committed verbatim (regenerate with
  `python3 tools/pflag/gen_golden_data.py gen`); `pixi run format` is
  not applied to them.
