# D18 — Heavy dependencies: glamour, pop, vhs

**Decision date:** 2026-12-14  
**Owner:** Elvis Kahoro  
**Status:** Accepted  
**Issue:** #87

## Choice

### glamour (markdown to ANSI)

- Write a bounded CommonMark + GFM parser in Mojo (no FFI, no goldmark binding).
- Ship a small lexer set (Go, Python, Mojo, JSON, shell, markdown) behind a
  lexer trait, not chroma's 400+.
- Order: markdown structure first; code blocks render unhighlighted until a
  lexer lands for their language.

### pop (email CLI)

- v0 builds MIME messages in Mojo and shells out for transport: SMTP over TLS
  via `curl --url smtps://` or `openssl s_client`; Resend over HTTPS via `curl`.
- Document the external binary as a runtime dependency of the wheel.
- Revisit a libssl FFI binding once Mojo 2.x C interop is available.

### vhs (terminal recording)

- PTY: bind libc `openpty`/`forkpty` in `tui.term`, modelled on
  charmbracelet/x/xpty.
- Terminal emulation: write in Mojo on top of the `tui.term` ANSI parser. No
  xterm.js/WASM.
- Output: SVG/HTML first. Defer PNG, GIF and ffmpeg.
- Sequencing: last in P4. No spike before glow and freeze ship.

## Rationale

Each choice avoids a hard external dependency in v0 (consistent with D17's
wheel model) while leaving a path to the heavier option later. Shelling out for
TLS is the cheapest correct option today; emulation and parsing are bounded
and testable with the golden approach used elsewhere.

## Affected scope

Unblocks P3 (`tui.glamour`) and P4 (`pop`, `vhs`) planning in
`docs/roadmap-charm-to-mojo.md`.
