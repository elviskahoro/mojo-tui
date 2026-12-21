"""tui.vhs: terminal recordings from tape files (VHS-001..).

Tapes are executed on a real PTY (`tui.term.spawn`) against the
`tui.term` emulator; output is static SVG (last frame) or HTML
(all frames stacked). GIF/MP4/WebM encoding (upstream ffmpeg) and
PNG screenshots are not ported (D18: SVG/HTML first).

Requirements (each pinned by a test with the same id):

- VHS-001: tape lexing/parsing into Type/Options/Args commands with
  `@speed`, repeat counts, Ctrl/Alt/Shift chains, and collected
  errors in upstream `line:col │ msg` form.
- VHS-010: the default theme palette (upstream style.go values).
- VHS-011: named themes (Dracula, GitHub Dark subset).
- VHS-020: settings pre-pass computes the grid from pixel size,
  padding, margin, and window bar (or explicit Rows/Columns).
- VHS-021: Source tapes inline (Output filtered, nesting rejected).
- VHS-022: execution drives the PTY and snapshots after commands;
  Hide suppresses frames until Show.
- VHS-023: Type/Sleep/keys/Ctrl/Alt/Shift/Wait/Copy/Paste/Env/
  Require/Screenshot commands execute.
- VHS-030: frame SVG has prolog, margin/window rects, window-bar
  circles, cell background runs, and themed text runs.
- VHS-031: multi-frame SVG renders the last frame.
- VHS-032: HTML stacks every frame as styled <pre> blocks.
"""

from tui.vhs.exec import (
    ExecResult,
    Executor,
    Frame,
    VhsSettings,
    run_tape,
)
from tui.vhs.html import render_frames_html
from tui.vhs.svg import render_frame_svg, render_frames_svg
from tui.vhs.tape import (
    TapeCommand,
    TapeError,
    TapeParser,
    TapeToken,
    lex_tape,
    parse_duration_ms,
    parse_tape,
)
from tui.vhs.theme import VhsTheme, default_theme, is_known_theme, theme_for
