# Spec corrections

Registry of places where a committed golden file contradicts tui-landscape
spec prose. Per the spec, **the golden is what upstream Go actually does**,
so each item below is either a spec error (the port follows the golden and
the spec should be fixed) or an upstream bug (the port fixes it as a D6
deviation and replaces the golden with the fixed expectation). The
implementing task that owns the requirement IDs makes the call, records it
here with the decision and evidence, and the owner upstreams the spec
corrections to SanhedrinTech/bristol-ventures (no PRs from `tui`; this file
is the record).

Source of the initial list: SanhedrinTech/bristol-ventures issue #20 §2
(goldens at `dbb1e62`). Every item is **pending**: no decision has been made
yet. Find the golden file behind an item with
`grep <REQ-ID> tests/goldens/<lib>/MANIFEST.tsv`.

| Requirement IDs | Area | Contradiction | Decision |
| --- | --- | --- | --- |
| COB-177, COB-112 | cobra/pflag | Current pflag adds `[=true\|false]` to every bool flag in cobra's default help (`-h, --help` included); the requirements pin help text without it, so every cobra help golden differs. 09-cobra §1.3's claim that fang is unaffected is probably wrong too. | pending |
| COB-283 | cobra | Contradicts D12 for `-o value`. | pending |
| COB-069 | cobra | In `-v parent`, the root's persistent bool `-v` takes `parent` as its value. | pending (W5.12 implements the golden: `traverse` looks flags up on the unmerged full set, so the shorthand is unknown there and consumes the next word) |
| COB-075 | cobra | 09-cobra COB-075 says the `TestUnknownFlagShouldReturnSameErrorRegardlessOfArgPosition` known failure "MUST reproduce as a failing (skipped) case", but the MANIFEST row for `exec/unknownflag/known_failure.json` says "the port must report unknown flag: --unknown" (a D6 fix). | D6 fix implemented (W5.12): an unknown long flag never consumes a flag-like next word, so `--unknown --namespace foo child --bar` reports `unknown flag: --unknown`, not upstream's `unknown command "foo"`; consuming a plain next word stays golden-identical (`find/nested/find_10`). The spec's "reproduce as failing (skipped)" clause should be dropped. |
| FLG-201 | pflag | The CSV error reads `bare " in non-quoted-field`. | spec error — follow golden (W5.10) |
| FLG-231, FLG-234 | pflag | Getters fail on an empty-default ipMask or ipNet. | spec error — follow golden (W5.10) |
| FLG-075, FLG-047 | pflag | A shared parent flag shows `Changed`, but `NFlag()` is 0. | spec error — follow golden (W5.8) |
| CLI-233 | fang | A subcommand that can't run prints help and returns no error. | pending |
| CLI-045, CLI-046 | fang | The man page renders shorthands as `--b`, lists hidden flags and drops defaults. | pending |
| CLI-154 | fang | `FOO= example` makes upstream panic. | pending |
| CLI-124 | fang | Title-casing uses full Unicode case mapping. | pending |
| LOG-080 | log | Invalid UTF-8 handling. | pending |
| LOG-122, LOG-126 | log | Logfmt quoting and key stripping. | pending |
| LOG-060, LOG-069, LOG-090 | log | Empty level style and badge wrapping. | pending |
| LOG-068, LOG-087 | log | Tabs become spaces. | pending |
| LOG-102 | log | JSON writes `\b` and `\f`. | pending |
| LOG-112 | log | Duration and Time encoding; an empty slog group produces invalid JSON. | pending |
| STY-191 | lipgloss | The z-order sort is not stable. | D6 deviation — fixed (W2.8) |
| STY-TREE-001 | lipgloss | Tree `Child` drops arguments. | pending |
| STY-TBL-020 | lipgloss | Table `At` panics on negative indices. | pending |
| STY-050 | lipgloss | The profile writer rewrites SGR. | spec error — follow golden (decided W2.3) |
| STY-194, STY-195 | lipgloss | Layers are clipped at any offset away from (0,0). | spec error — follow golden (decided W2.8) |
| STY-057 | lipgloss | The requirement says the property bitset "MUST hold at least 54 keys"; the pinned upstream (lipgloss a79c946) defines 50 prop keys (bold..linkParams, bits 0-49), and `attrs_test.go` pins the 64-bit-ness (bool props at bit index >= 32 round-trip), not a count. | spec error — follow golden (decided W2.4) |
| FORM-168 | huh | The error is cleared by FORM-169 before it shows. | pending |
| FORM-072 | huh | The spinner appears only after 25 ms. | pending |
| FORM-188 | huh | The default theme is Charm upstream but Monokai under D8. | pending |
| TERM-053, TERM-057 | ultraviolet | A lone cursor-position reply decodes as a modified F3 key. | spec error — follow golden (W1.6) |
| — | ultraviolet | Scanner panics: a CSI with more than 32 parameters; nil colour events. | D6 deviation — fixed (W1.6) |
| TERM-065 | ultraviolet | `CSI ? u` reports flags 0. | spec error — follow golden (W1.4) |
| TERM-058 | ultraviolet | `CSI 25~` decodes as F13 without terminfo. | spec error — follow golden (W1.3) |
| TERM-187 | ultraviolet | Setters re-send their sequence every call. | spec error — follow golden (W1.11) |
| TERM-181, TERM-185 | ultraviolet | Flush/reset cursor moves are deferred to the next render. | spec error — follow golden (W1.11) |
| TERM-139 | ultraviolet | ICH vs IRM. | pending |
| TERM-155 | ultraviolet | `MoveTo` always sends an absolute sequence. | pending |
| TERM-099 | ultraviolet | Win32 surrogate pairs. | spec error — follow golden (W1.6) |
| RT-049 | bubbletea | `Println` in alt screen. | pending |
| RT-025 | bubbletea | Cancel cause. | spec error — follow golden (W3.1) |
| RT-123, RT-125, RT-127 | bubbletea | Cite upstream goldens that merge frames; use the new `program/*` goldens. | pending |
| TERM-099 | ultraviolet | Win32 surrogate pairs. | pending |
| RT-049 | bubbletea | `Println` in alt screen: the golden (print/println_altscreen, tagged DEVIATION) shows upstream still emitting the insert-above sequence; RT-049 says no-op. | D6 deviation — port emits nothing (decided W3.7; tests/test_w37_renderer.mojo test_w37_rt_049_deviation_println_altscreen_noop) |
| RT-025 | bubbletea | Cancel cause. | pending |
| RT-123, RT-125, RT-127 | bubbletea | Cite upstream goldens that merge frames; use the new `program/*` goldens. | follow the `program/*` goldens (decided W3.7; driven byte-exact in tests/test_w37_renderer.mojo) |
| CMP-TBL-017 | bubbles | Relies on upstream tests that are skipped. | pending |
| CMP-VP-019, CMP-VP-030 | bubbles | Wide-character horizontal scroll renders an extra row. | pending |
| STY-120 | lipgloss | Underline(true) + UnderlineStyle emits both parameters (`4;4`), not one. | spec error — follow golden |

Legend: *pending* = contradiction recorded, decision deferred to the task
that implements the requirement IDs. When a task decides, replace the
decision cell with `spec error — follow golden` or `D6 deviation — fixed`,
with a short evidence note (golden path, upstream source) appended below.

## Decisions

- **RT-025 (decided W3.1, task elviskahoro/tui#33): spec error — follow
  golden.** The spec says cancelling the external token makes `run()`
  return an error "that is ErrProgramKilled and wraps the token's cause".
  The golden `tests/goldens/bubbletea/lifecycle/lifecycle.json`
  (`RT-025_context_cancel_cause`) pins what Go actually does: the error is
  `"program was killed: context canceled"` with `is_custom_cause: false` —
  the custom cancel cause is NOT wrapped into the run error. The port
  follows the golden (`RunError` carries no cause; `CancelToken` is a
  bare cancelled flag — src/tea/program.mojo), asserted in
  `tests/test_w31_program.mojo` (`test_w31_rt_025_external_cancel_golden`,
  which also checks the cause text never leaks into the message).
  Upstream the owner should reword RT-025 to "…returns an error that is
  ErrProgramKilled wrapping context.Canceled (the token's cause is not
  wrapped)".

- **TERM-187 (decided W1.11, task elviskahoro/tui#22): spec error — follow
  golden.** `tests/goldens/ultraviolet/screen/setters_repeated.golden`:
  every screen setter queues its sequence on every call — upstream
  `TerminalScreen` stores the state and writes the encoder output
  unconditionally (terminal_screen.go setters); there is no change
  detection anywhere. The spec's "(inferred)" change-detection wording is
  the error. The port mirrors upstream (state stored, sequence queued
  each call), asserted byte-exactly in
  `tests/test_w111_screen.mojo` (`test_w111_term_187_setters_repeated`).
  Upstream the owner should drop the "only when changed" clause.

- **TERM-181, TERM-185 (decided W1.11, task elviskahoro/tui#22): spec
  error — follow golden.** The spec says Flush "writes" the cursor move
  and Reset's move to the last row is written by Reset. The goldens
  (`screen/cursor_visible_positioned.golden`,
  `screen/inline_cursor_at_last_column.golden`,
  `screen/reset_defaults.golden`,
  `screen/program_status.golden`) show what Go actually does: the moves
  go through `TerminalRenderer.MoveTo`, whose bytes stay queued in the
  renderer's buffer and only reach the writer with the next
  `Render`'s flush (an empty flush therefore writes nothing). The port
  mirrors this (screen `flush`/`reset` call `rend.move_to`, whose output
  lands in the next render), asserted in
  `tests/test_w111_screen.mojo`
  (`test_w111_term_181_182_cursor_visible_positioned`,
  `test_w111_term_181_inline_cursor_at_last_column`,
  `test_w111_term_178_185_reset_defaults`,
  `test_w111_term_105_185_program_status_reset_restore`).
  Upstream the owner should reword both requirements around the deferral.

- **FLG-075, FLG-047 (W5.8, tui-r9y): spec error — follow golden.**
  `scenarios/shared_flags_add_flag_set.json`: after the child parses
  `--config/--debug`, the parent's shared flags show `changed: true` but
  the parent observation's `visit_order` (its actual map) is `[]`, so
  upstream `NFlag()` is 0 for the parent. `NFlag()` counts the set's own
  actual map, not global flag state; the spec's "number of distinct flags
  set" wording is the error. The port implements `n_flag() ==
  len(actual)` (src/pflag/flagset.mojo), asserted in
  tests/test_w58_pflag_flagset.mojo (`test_FLG_075_shared_flags_visible_everywhere`,
  `test_FLG_047_n_flag_counts_this_set_only`). Upstream the owner should
  tighten FLG-047's wording to "flags set through this set".

- **STY-057 (decided W2.4, task elviskahoro/tui#26):** spec error. The
  golden `tests/goldens/lipgloss/getters/getters.json` (`inline_border_left`
  case, requirement ids STY-057) and upstream `attrs_test.go`
  `TestBoolPropsBeyond32Bits` pin a 64-bit bitset with keys beyond bit 31
  round-tripping; neither pins a key count, and the pinned lipgloss
  `a79c946` defines exactly 50 keys (bold..linkParams). The "54 keys"
  count in the spec is stale. `tui` follows the golden: `UInt64` bitset
  with upstream's exact 50 key bits (`src/style/style.mojo`), verified by
  the golden case and a port of the upstream test
  (`tests/test_w24_style.mojo`, `test_w24_sty_057_bool_props_beyond_32_bits`).
  Upstream fix: correct 01 §4.6 STY-057 to "50 keys, 64-bit bitset, boolean
  props with bit index >= 32 MUST round-trip".
| Requirement IDs | Area | Contradiction | Decision |
| --- | --- | --- | --- |
| TERM-107 | ultraviolet | Not in issue #20 §2, found while implementing W1.8: the spec (and upstream's own doc comment) says `NewCell` "keeps only the first grapheme", but upstream `NewCell` stores the whole input string and measures it with the width method; the goldens pin that (input `"ab"` → cell `["ab", 2]`, `"日本"` → `["日本", 4]`). | spec error — follow golden. Evidence: `tests/goldens/ultraviolet/cell/new_cell.json` (TERM-107 rows) vs ultraviolet `cell.go` `NewCell` at a45b7c86; W1.8 implements the golden behaviour (`src/term/cell.mojo` `new_cell`). The spec prose and upstream doc comment should be fixed upstream. |

Notes:

- TERM-109 (IsZero must terminate): not a golden contradiction. The Go
  hazard is `runtime.ifaceeq` recursion on colours with embedded
  interfaces; `tui` colours are plain values, so `IsZero` is structurally
  terminating (field-wise, no recursion). Exercised by the equality golden
  (`tests/goldens/ultraviolet/cell/equality.json`).
- The `0x9c is not ST` draw golden (`tests/goldens/ultraviolet/styled/draw.json`)
  carries a raw 0x9c byte, which Mojo strings cannot hold; W1.8 runs it
  through a byte-level Draw entry (`print_string_draw_bytes`) so the
  pinned behaviour — 0x9c does not count as the two-byte ST — is still
  compared byte for byte.
- **STY-050 (decided W2.3, task tui#25): spec error — follow golden.** The
  spec prose said Ascii "strips colours but keeps other SGR", implying
  byte passthrough of the surviving parameters. The goldens
  (`tests/goldens/lipgloss/profile/writer/*.golden`, generated from
  colorprofile v0.4.3) show the writer *re-serialises every SGR
  sequence*: SGR 0 becomes the empty parameter (`ESC[0;1;...m` →
  `ESC[;1;...m`), colon sub-parameters flatten to semicolons (`4:3` →
  `4;3`), and colour parameters re-emit through `Profile.Convert` — while
  non-SGR sequences (CSI, OSC titles, OSC 8) pass through byte for byte
  and TrueColor passes the whole stream through unchanged. Evidence:
  `raw_sgr_reset_variants.*.golden` and `underline_color_curly.*.golden`
  (the `[;1m` and `4;3` shapes), generated by
  `tests/goldens/gen/cmd/lipgloss/profile.go`. The tui port implements
  the golden behaviour (`src/style/profile.mojo`, `downsample`/
  `handle_sgr`); the spec's parenthetical W0.5 confirmation already
  describes the parameter-level drops correctly, so only the implicit
  "passthrough" reading needs correcting upstream.

- **STY-120 (decided W2.5, task elviskahoro/tui#27):** spec error. The
  goldens `tests/goldens/lipgloss/style/underline/single.golden` and
  `style/underline/curly.golden` (requirement ids STY-120) pin
  `ESC[4;4m` and `ESC[4;4:3m`: upstream `Render` appends the underline
  flag from `Underline(true)` and then the style parameter from
  `UnderlineStyle(s.ul)`, so both appear in one sequence. The spec's
  parameter list ("underline style (`4` single, `4:2` double, ...)")
  reads as a single entry. `tui` follows the golden: both parameters are
  emitted (`src/style/render.mojo` `AnsiStyle.underline_style` called
  after `underline(True)` in `Style.render`), verified by
  `tests/test_w25_render.mojo` (`test_w25_sty_123_to_127_runs_and_space_styler`,
  golden cases `underline/single` and `underline/curly`). Upstream fix:
  clarify 01 §4.10 STY-120 that the underline flag and the underline
  style parameter are both present when both are set.

- **TERM-065 (decided W1.4, task elviskahoro/tui#15): spec error — follow
  golden.** The spec says a missing flags parameter reports -1
  (00-terminal.md section 4.6, TERM-065), reading upstream's
  `flags, _, _ := pa.Param(0, -1)` (decoder.go#L399) as "missing ->
  default". What Go actually does is report 0: ultraviolet's `parseCsi`
  scans the '?' prefix byte as a parameter byte over a local
  zero-initialised parameter array, so `CSI ? u` yields the parameter
  list [0] and `Param(0, -1)` reads the zero. The golden
  `tests/goldens/ultraviolet/decode/kitty_keyboard.json` pins flags 0
  for `CSI ? u` (and 0 for `CSI ? 0 u`), and `tui` replicates the
  scan exactly (`src/term/kitty.mojo` `_scan_csi`: zero-initialised
  first slot, prefix re-scanned as a parameter byte), asserted byte for
  byte in `tests/test_w14_kitty_keyboard.mojo`
  (`test_w14_term_065_keyboard_enhancements_report`). The -1 default
  survives only for a truly empty parameter list, which cannot occur on
  this surface. Upstream the owner should reword TERM-065 to "missing
  parameter reports 0 (the zero-initialised slot); -1 is unreachable
  from the CSI ? u form".
- **TERM-058 (decided W1.3, task elviskahoro/tui#14): spec error —
  follow golden.** `tests/goldens/ultraviolet/keytable/default.json` pins
  the default lookup table: `CSI 25~`..`CSI 34~` are F13..F20 (codes
  1114168..1114175) with no terminfo database loaded, and there is no
  F21+ (`CSI 35~` absent). `keytable/legacy_flag_diffs.json` pins that
  the FKeys legacy flag changes nothing by itself (it only affects
  terminfo-derived keys). The port follows both
  (`src/term/key_table.mojo` `build_keys_table`, asserted in
  `tests/test_w13_input_decoder.mojo` `test_w13_term_058_fkeys`).
  Upstream the owner should state that F13-F20 come from the built-in
  VT220 tilde table and F21+ require terminfo.

- **TERM-045 (decided W1.3, task elviskahoro/tui#14): spec error —
  follow golden.** The spec describes invalid UTF-8 leads as U+FFFD
  replacement. The goldens pin what Go actually does
  (`decode/high_bytes.json`, `decode/utf8.json`): an invalid UTF-8 lead
  byte decodes to an Unknown event whose text is the UTF-8 re-encoding of
  the raw byte as a Latin-1 rune (Go's deprecated `string(byte)`
  conversion in `decoder.go` `parseUtf8`), consuming exactly one byte.
  The port reproduces the re-encode (`src/term/decoder.mojo`
  `_parse_utf8`), asserted byte for byte in
  `tests/test_w13_input_decoder.mojo`
  (`test_w13_term_045_invalid_utf8`). Upstream the owner should
  reword TERM-045 around the Latin-1 re-encode (or upstream the fix to
  ultraviolet; until then the golden is the contract).

- **TERM-050, TERM-051 (decided W1.3, task elviskahoro/tui#14): spec
  error — follow golden.** Two URxvt quirks the spec prose does not
  describe, both pinned by `decode/csi_tilde_keys.json`: a CSI that
  stops on a `$` intermediate with no final byte re-parses with `~` in
  its place and adds shift (the URxvt `CSI <n> $` shift-modified keys),
  and an unknown tilde number under `$` yields the raw-flavoured
  Unknown rather than UnknownCsi. The port reproduces both
  (`src/term/decoder.mojo` `_parse_csi` `$` reparse), asserted in
  `tests/test_w13_input_decoder.mojo`
  (`test_w13_term_050_051_tilde_keys`). Upstream the owner should add
  the URxvt reparse clause to TERM-050/TERM-051.

- **TERM-053, TERM-057 (decided W1.3, task elviskahoro/tui#14; the same
  call the W1.6 reply port makes): spec error — follow golden.** Only
  DECXCPR (`CSI ? row;col R`) is a cursor-position event; a plain
  `CSI row;col R` shares bytes with modified F3, and the goldens pin
  both resolutions: the stateless decoder reports both on row 1 with a
  modifier-looking column (a Multi of modified-F3 and the position —
  `decode/csi_letter_keys.json`), and the scanner resolves the sequence
  through the lookup table first (`keytable/default.json`, 15
  disagreeing rows exactly the F3/CPR family). The port implements both
  halves (`src/term/decoder.mojo` `'R'` dispatch with the bare-`CSI R`
  letter-table fallthrough, `src/term/key_table.mojo` table-first
  lookup), asserted in `tests/test_w13_input_decoder.mojo`
  (`test_w13_term_053_f3_cpr_ambiguity`,
  `test_w13_term_057_lookup_table`). Upstream the owner should reword
  TERM-053 around the dual report and TERM-057 around the table-first
  resolution.

- **Scanner panics, CSI with more than 32 parameters and nil colour
  events (decided W1.6, task elviskahoro/tui#17): D6 deviation —
  fixed.** The goldens record two upstream crashes as `{panic}` rows:
  `tests/goldens/ultraviolet/decode/replies.json` case 94 (a CSI with 33
  parameters panics the stateless decoder's parameter array, upstream
  `decoder.go` `parseCsi` indexing past `maxParams`), and
  `tests/goldens/ultraviolet/events/event_methods.json` (`String()` on a
  BackgroundColor/CursorColor event with a nil colour panics upstream
  `event.go`; `IsDark()` on a nil CursorColor panics too). `tui` fixes
  both instead of porting the crash: a CSI beyond 32 parameters flows
  through the stateless path as a raw Unknown (`src/term/replies.mojo`
  `_collect_params` cap) so the scanner never panics, and a nil colour
  renders as the empty string and counts as dark (`Event.string`/
  `is_dark`). Both fixes are asserted in
  `tests/test_w16_replies.mojo` (`test_w16_term_100_unknown_csi_ss3_dcs`
  drives the 33-parameter case and `test_w16_d6_upstream_panics_fixed`
  plus `test_w16_term_088_colour_events_is_dark` drive the nil-colour
  rows). Upstream the owner should cap `parseCsi` at `maxParams` and
  nil-guard the event methods.

- **TERM-053, TERM-057, lone cursor-position reply (decided W1.6, task
  elviskahoro/tui#17): spec error — follow golden.** The spec describes
  the cursor-position reply (CPR) as a position event, but
  `tests/goldens/ultraviolet/decode/replies.json` pins what Go actually
  does: only the DEC-extended form `CSI ? row;col R` produces a
  CursorPosition event; a plain `CSI row;col R` decodes through the
  modified-function-key lookup table, so a lone `CSI R` is the F3 key
  (`KEY_F1+2`) and `CSI 1;mod R` is F3 with that modifier — the reply and
  the F3 key sequence share bytes and upstream resolves them as keys
  (terminal_reader.go reply table; the same table row backs TERM-057's
  scan surface). `tui` implements the table exactly
  (`src/term/replies.mojo` `_build_reply_lookup_table`) and the golden
  cases are compared byte for byte in `tests/test_w16_replies.mojo`
  (`test_w16_term_085_osc_terminators_and_cancels` .. reply-table rows).
  Upstream the owner should state that only DECXCPR (`CSI ? ... R`) is a
  position event and the unprefixed form is key-encoded F3.

- **TERM-099, Win32 surrogate pairs (decided W1.6, task
  elviskahoro/tui#17): spec error — follow golden.** The goldens pin two
  layers: stateless decode of one UTF-16 surrogate half yields a key
  event with U+FFFD text and reports consuming more bytes than it was
  given (`tests/goldens/ultraviolet/decode/win32_input.json` cases 25-26
  and the `n_exceeds_buffer` marker in `scan/split_reads.json`), while
  the scanner holds the half and recombines the pair into the real code
  point when the second half arrives (upstream `terminal_reader.go`
  surrogate buffer). `tui` reproduces both layers exactly (stateless
  U+FFFD per half plus the over-report, scanner recombination), asserted
  in `tests/test_w16_replies.mojo` (`test_w16_term_099_win32_input_mode`
  and the split-reads over-report marker check). Upstream the owner
  should describe the two-layer behaviour and the over-report explicitly.

- **STY-191 (decided W2.8, task elviskahoro/tui#30):** D6 deviation —
  fixed. Upstream's `Compositor.flatten` sorts with `slices.SortFunc`,
  which is unstable, so equal-z layers draw in an unspecified order; the
  golden `tests/goldens/lipgloss/layer/mixed_z_many.golden` (40 layers
  at (0,0) with z=i%3) pinned Go's pdqsort artifact `R` (M17), while
  STY-191 MUSTs a stable sort and the generator's own
  `layer/hit.json` field `mixed_z_many_stable_expectation` records the
  intended winner `M38`. The port implements the stable order
  (equal z keeps flatten order, so the last-added equal-z layer draws on
  top and wins `Hit`; `src/style/canvas.mojo` `_flatten`), and the two
  golden fields that pinned the unstable artifacts are replaced with the
  fixed expectations: `mixed_z_many.golden` holds `M` and `hit.json`'s
  `mixed_z_many_hit_0_0` holds `M38` (MANIFEST rows tagged DEVIATION).
  `equal_z_many` already matched the stable order (`D`, `L29`).
  Verified by `tests/test_w28_layer.mojo`
  (`test_w28_sty_191_flatten_stable_sort_and_bounds`,
  `test_w28_all_layer_goldens`). Upstream fix: replace
  `slices.SortFunc` with `slices.SortStableFunc` in lipgloss `layer.go`
  `flatten` at a79c946.

- **STY-194, STY-195 (decided W2.8, task elviskahoro/tui#30):** spec
  error — follow golden. `Compositor.Render` sizes its canvas
  `bounds.Dx() x bounds.Dy()` rooted at (0,0) while layers draw at their
  absolute bounds, so anything outside that window is clipped — negative
  coordinates (`layer/negative_offset.golden`,
  `layer/only_negative.golden`) and, less obviously, positive offsets
  past the bounds size (`layer/positive_offset_only.golden` renders
  blank; the GC layer at absolute (7,7) is lost in
  `layer/children_offsets.golden`). The spec prose already says "keep
  parity" (STY-195) and STY-194's canvas-sizing sentence is exactly what
  upstream does, so the port keeps the behaviour
  (`src/style/canvas.mojo` `Compositor.render`), pinned byte for byte by
  the goldens in `tests/test_w28_layer.mojo`
  (`test_w28_sty_194_render_canvas_sizing_and_refresh`,
  `test_w28_sty_195_negative_offsets_clip`). Upstream fix: clarify 01
  §4.16 STY-194 that the bounds-sized canvas is rooted at (0,0) and
  layer draws are not translated by `bounds.Min`, so content outside
  `[0, Dx) x [0, Dy)` is clipped at any offset.

## 03-components requirements not met as written

Found while closing the CMP coverage gaps (issues #42-#51). Each entry is a
MUST that the current port deliberately does not follow; nothing is faked.

| Requirement IDs | Area | Gap | Decision |
| --- | --- | --- | --- |
| CMP-CORE-001, CMP-CORE-005 | all components | Components expose per-kind `update_key` / `update_tick` / `update_blink` methods returning data (`BlinkCmd`, `NextTick`), not `update(Msg[A]) -> Cmd[A]`, and there is no closed `BubblesMsg` variant. Runtime-agnostic components keep tests free of the program runtime (D1/D2). | owner-decided 2026-12-14 (Q1 option C): CMP-CORE-001 is per-kind update methods plus an optional `update(msg)` adapter where a component takes several message kinds (`ListModel.update(ListMsg)`); CMP-CORE-005 is no central `BubblesMsg`, the app-level union is the app's own. docs/decisions/q1-component-messages.md |
| CMP-LST-023, CMP-LST-025 | list | `ListModel.update(msg: ListMsg)` is the concrete dispatcher in upstream order (ForceQuit, `FilterMatchesMsg`, spinner tick, status timeout, filtering/browsing); while browsing every message reaches the delegate, then the cursor is clamped. Messages and cmds are the closed data types `ListMsg`/`ListCmd` (no generic `Msg[A]`). | done (#372) |
| CMP-LST-029, CMP-LST-045 | list | `SetSpinner`/`ToggleSpinner`/`StartSpinner`/`StopSpinner` are ported (`StartSpinner` returns a tick `ListCmd`). CMP-LST-045 has no generic `ItemDelegate[I]` trait: the delegate is the `DefaultDelegate` enum (kind + data) whose `update(msg, selected_index)` returns a `DelegateResult` (cmd, status message, remove/select/set item) that the list applies. Owner-approved (#372); docs/decisions/w0-3-stored-callbacks.md. | done (#372) |
| CMP-TA-003, CMP-TA-004 | textarea | `TextAreaStyles` is now the full StyleState (base, text, line_number, cursor_line_number, cursor_line, end_of_buffer, placeholder, prompt, selection) with `styles` (focused) and `blurred_styles`; `view_styled` renders line numbers and Base, default goldens byte-exact. Selection style is stored but not yet painted by `view_styled`; Base frame size is not subtracted from the width. | partial |
| CMP-TA-019 | textarea | Wrapping is recomputed, not memoized. Not observable (performance only). | accepted deviation |
| CMP-TI-042 | textinput | The package-level `Blink()`/`Paste()` commands are not ported; the glue reads the clipboard (`tui.tea` `read_clipboard_seq`) when `is_paste_key` is true and calls `paste_msg` / `clipboard_error`. Initial blink is `Cursor.update_initial_blink`. | partial |
| CMP-TA-060 | textarea | `copy_selection` returns the text to write; the OSC 52 write command itself is the glue's job (`tui.tea` `set_clipboard_seq`). | partial |
| CMP-CORE-008 | all | Only help has `Styles(is_dark)`; the other `DefaultStyles` are dark-only. | partial |
