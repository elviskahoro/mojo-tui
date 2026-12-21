"""tui.sequin: human-readable ANSI sequences (SEQ-001..).

Requirements (each pinned by a test with the same id):

- SEQ-001: `explain_bytes` walks sequences with the term SeqParser and
  renders one `Kind seq: explanation` line per sequence, upstream
  sequin's format without colour styling.
- SEQ-002: `explain_text` is the String-input convenience wrapper.
- SEQ-010: Go `%q` quoting of sequence bytes (no surrounding quotes).
- SEQ-011: introducer/terminator trimming of the quoted form.
- SEQ-012: SGR explanation incl. 256/RGB extended colours.
- SEQ-013: cursor/screen/line/mode/kitty/XT CSI explanations.
- SEQ-014: OSC title/cwd/hyperlink/notify/colours/pointer/clipboard/
  reset/finalterm explanations; invalid shapes are errors.
- SEQ-015: DCS termcap requests; ESC 7/8/>=/\\ explanations.
- SEQ-016: Ctrl C0/C1 names; raw mode passes text through and quotes
  sequences without explanations.
"""

from tui.sequin.explain import (
    ctrl_name,
    explain_bytes,
    explain_text,
    go_quote_content,
    trim_sequence,
)
