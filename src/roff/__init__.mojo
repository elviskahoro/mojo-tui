"""tui.roff: the shared roff writer (README decision D13).

One roff writer for the whole CLI stack: cobra's per-command man pages
(`tui.cobra.doc.man_docs`, 09 §4.19) and fang's single `man` page
(06 §4.3, lands with the fang task) both emit through this package. Where
upstream differs (go-md2man's roff renderer for cobra vs muesli/roff for
fang/mango), D13 says to take whichever behaviour is simpler in Mojo; this
package implements the go-md2man v2.0.6 semantics pinned by the cobra doc
goldens (`tests/goldens/cobra/docs/`).

Upstream (read for behaviour only):

- cpuguy83/go-md2man v2.0.6 `md2man/roff.go` — escape rules, block tags and
  the title/heading/paragraph emission order.
- russross/blackfriday v2.1.0 `inline.go`/`block.go` — the inline constructs
  cobra's man markdown uses (escapes, emphasis/strong, code spans, raw HTML
  spans, soft line handling); parsed by `tui.roff.md2man`.

Mojo 1.2 has no wall clock, so date-bearing emitters take the time from the
caller (`tui.cobra.doc.gotime`).
"""

from tui.roff.writer import (
    RoffWriter,
    escape_line,
    escape_text,
)
from tui.roff.md2man import render_man_markdown
