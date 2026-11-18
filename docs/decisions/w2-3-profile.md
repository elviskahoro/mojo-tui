# W2.3: background detection, profiles, downsampling (spec 01 §4.4-§4.5)

Task W2.3 (elviskahoro/tui#25, tracked in SanhedrinTech/bristol-ventures#19).
`src/style/profile.mojo` (writer/detection), `src/style/query.mojo`
(background query), `src/term/seq.mojo` (sequence decoder) and
`src/term/tty.mojo` (POSIX plumbing) are the Mojo port of
`charmbracelet/colorprofile` v0.4.3 plus the `x/ansi` v0.11.9 pieces it
delegates to and lipgloss v2 `query.go`/`terminal.go`/`writer.go`.
Behaviour is pinned byte for byte by `tests/goldens/lipgloss/profile/`
(see `tests/goldens/README.md`); terminal-dependent behaviour (raw mode,
pty replies, detection on real descriptors) is pinned by the pty tests in
`tests/test_w23_query.mojo` (spec §5.4, issue #20 §1: not golden-covered).
This note records the semantics that were derived from upstream source and
the Mojo-dialect findings, so W2.4/W2.5 can build on them.

## Downsampling (STY-050)

- **Convert lattice** (colorprofile `Profile.Convert`): NoTTY/Ascii → nil;
  TrueColor passthrough; basic (0-15) passthrough; indexed passthrough
  except ANSI (→ nearest 16); everything else → nearest 256 (ANSI256) or
  nearest 16 (ANSI). The W2.2 `Profile` value ordering (NoTTY 0 < Ascii 1
  < ANSI 2 < ANSI256 3 < TrueColor 4) is exactly upstream's comparison
  lattice. Upstream's per-profile conversion *cache* is a pure
  optimisation and is not replicated (Mojo has no module-level mutable
  globals).
- **`Convert256`** is the tmux algorithm: 6-cube mapping with the
  0/95/135/175/215/255 levels, exact-match early-out, grey index
  `(greyAvg-3)/10` with Go's truncating `int` division (Mojo `//` floors,
  so the grey index is computed through `Int(Float64(t)/10.0)`), and the
  cube-vs-grey decision by `go-colorful` `DistanceHSLuv`. HSLuv is ported
  from go-colorful v1.4.1 `hsluv.go` with its exact constants (rounded
  D65 white `0.95045592705167, 1, 1.089057750759878`, the XYZ→RGB matrix,
  kappa/epsilon, and the 0..100 rescaled s/l); the 517-row
  `profile/convert.json` golden (216-cell RGB grid, grays, palette
  colours, all 256 indexed colours × 5 profiles) passes byte for byte,
  including every cube/grey boundary the grid crosses.
- **`Convert16`** goes through the transcribed 256→16 table
  (`ansi256To16`; decimal-string encoding per the D5 table convention —
  `tools/profile/gen_goldens.py` extracted it from the pinned upstream
  `color.go`; hand-transcribing it was how *not* to do it).

## The writer (STY-048/STY-050)

- One-shot `profile_write`: TrueColor passes bytes through unchanged;
  NoTTY-and-below strips all escape sequences (`tui.term.seq.strip`);
  Ascii/ANSI/ANSI256 run `downsample`. This is the STY-050 golden
  behaviour recorded in docs/spec-corrections.md: the writer does not
  pass SGR bytes through — it *re-serialises* every SGR sequence
  (SGR 0 becomes the empty parameter `[;1m`, `4:3` flattens to `4;3`,
  colour parameters re-emit through `Convert`), while non-SGR sequences
  (CSI, OSC 8, titles) pass through byte for byte.
- `handleSgr` ports the upstream parameter walk exactly, including the
  below-ANSI drops of every colour parameter (30-39, 40-49, 58/59,
  90-107) while non-colour parameters survive, and the underline-colour
  quirk that basic colours cannot use the 30-37 forms there (`58;5;n`).
- `ReadStyleColor` is ported in full (ITU T.416 forms: legacy
  `38;2;r;g;b`, colon `38:2:r:g:b`, `38;5;n`/`38:5:n`, RGBA (6),
  transparent (1), and the colour-space-id-prefixed variants). Two dead
  edges deviate, documented in the module doc: CMY/CMYK convert to RGBA
  with `r=(1-c)(1-k)` at read time (upstream stores `color.CMYK`; no
  golden reaches it), and `Convert(nil)` returns nil instead of
  upstream's `MakeColor(nil)` panic path.
- The sub-parameter model is upstream's flattening: `4:3` packs as two
  parameters, the first with a has-more flag, so the writer emits `4;3`
  and `ReadStyleColor` can distinguish `38;5;n` from `38:5:n`. The
  32-parameter cap (bytes beyond it ignored) matches upstream's fixed
  buffer.

## Detection (STY-051)

`env_color_profile`/`color_profile`/`detect_profile` port `env.go` with
`strconv.ParseBool` semantics (`1/t/T/true/TRUE/True` true, everything
else — including `0`-prefixed or invalid — false, i.e. the error path).
The pinned table is the unix half of upstream `env_test.go`
(`tests/w23_profile_data.mojo`): TERM=dumb → NoTTY unless forced;
NO_COLOR caps at Ascii *and beats CLICOLOR_FORCE*; CLICOLOR_FORCE forces
at least ANSI and lets a higher env profile win (so dumb+truecolor+forced
→ TrueColor); COLORTERM upgrades unless under screen/tmux; `*256color` →
ANSI256; `*direct` and the known true-colour terminal names → TrueColor.

**Deferred:** upstream `Detect` additionally takes the max with the
terminfo database profile (Tc/RGB capabilities) and the `tmux info`
profile on a TTY. Those steps can only ever *upgrade* a profile (never
downgrade or error), need a terminfo binary-database reader and a `tmux`
subprocess respectively, and are unreachable in tests/CI; the STY-051
SHOULD list (NO_COLOR, CLICOLOR_FORCE, COLORTERM, TERM, tty-ness) is
implemented completely. Follow-up tracked with W2.5's render context.

## Print family (STY-049)

- lipgloss's package-global `Writer` (detected once from stdout +
  `os.Environ()` at import) becomes per-call detection — spec 01 §3.2
  forbids implicit init in Mojo, and the only observable difference is
  when the environment changes mid-process.
- `Print`/`Println`/`Fprint`/`Fprintln`/`Sprint`/`Sprintln` take String
  operands with `fmt.Fprint` spacing rules (no separators for Fprint,
  spaces + trailing newline for the ln family). The `Printf` format
  variants need a formatting layer and are deferred with the Style API
  (W2.4+); deviation recorded here.

## Background query (STY-035..STY-041)

- Request bytes are the W0.5-confirmed pair `ESC]11;?BEL` + `ESC[c`
  written as ONE string; replies are decoded until DA1 (`CSI ? ... c`).
  OSC 11 replies with exactly two `;`-parts are parsed with `XParseColor`
  (`#RGB`/`#RRGGBB`, `rgb:R/G/B`, `rgba:R/G/B/A`, 16-bit components
  shifted `> 0xff → >> 8`); any other part count is ignored but the scan
  continues; DA1 without a colour is "no colour, no error" (STY-040).
- The 2 s timeout is `poll(2)` with a wall-clock deadline (spec 01 §3.2
  replaces upstream's goroutine-timer cancel reader). Partial sequences
  across reads accumulate through the decoder's carry state — and, less
  obviously, through the **parser**: OSC string data collected in an
  earlier read lives in the parser, so the parser must persist across
  reads (upstream reuses one `ansi.Parser`; a fresh parser per read drops
  the first half of a split OSC 11 reply — found the hard way).
- Every attempt raw-modes the queried fd and restores the saved termios
  on every exit path, errors included (STY-037). Verification note: after
  a raw round trip macOS reports PENDIN (0x20000000) in c_lflag — the
  identical syscalls in C and Go produce the same artifact — so the test
  comparison masks the kernel status bits (PENDIN, FLUSHO).
- STY-042 (Windows CONIN$/CONOUT$) stays deferred per the spec's own
  "MAY be deferred (non-goal for v0)".

## Foreign-pthread findings (Mojo 1.2.0)

The pty responder thread surfaced three new constraints beyond the W0.2
findings (documented in `tests/test_w23_query.mojo`):

- No Strings in a struct shared with a foreign pthread and no passing
  such a String to a helper inside the thread entry: it segfaults the
  *compiler*. Fixed-size `SIMD[DType.uint8, N]` byte buffers work.
- No raising calls inside a foreign pthread (exception unwinding crashes
  the runtime): the responder uses raw `write(2)` via `external_call`,
  not `tui.term.tty.write_fd`.
- Never discard an `external_call` result with `_ =`: the call is treated
  as dead code and *eliminated* — a discarded `write(2)` never happens.
  Results are stored into the shared plan and asserted by the main
  thread. (`_ = write_fd(...)` is fine: the Mojo wrapper uses its result
  internally.)

Also: `std.time.sleep` takes **seconds** (Float64), and the per-test
times `std.testing` reports for thread tests are wildly wrong (hundreds
of seconds reported for sub-second runs) — trust wall-clock time.

## Coverage calls

- **STY-048** ("Render emits colours at full fidelity; never consults the
  terminal") is about `Style.Render`, which lands with W2.4/W2.5. The
  writer goldens pin its observable half here: the inputs are
  full-fidelity lipgloss renders and TrueColor passes them through
  byte-identical. The requirement is deferred to the render-pipeline task
  with its style goldens, like STY-010 was in W2.2.
- **STY-042/043/044** remain deferred per the spec (Windows console
  paths; the lazy `compat` globals, replaced by eager light_dark + explicit
  detection per Q2's 2026-11-18 decision).

## Spec contradictions

STY-050 ("the profile writer rewrites SGR") from issue #20 §2 is decided
in docs/spec-corrections.md: spec error — follow golden. No other §4.4/
§4.5 requirement ID appears in #20 §2, and every golden row in scope
matches the spec prose.
