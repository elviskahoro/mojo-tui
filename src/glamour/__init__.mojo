"""tui.glamour: Markdown to ANSI (Charm glamour, D18).

A bounded CommonMark + GFM parser written in Mojo (no FFI, no
goldmark), rendering through `tui.style` with the seven upstream
themes. Upstream Go is read for behaviour only.

Requirements (each pinned by a test with the same id):

- GLAM-001: themes `dark`, `light`, `pink`, `ascii`, `notty`,
  `dracula`, `tokyo-night` are known; an unknown theme raises.
- GLAM-002: `ascii`/`notty` emit no ANSI escapes and ASCII-only
  decoration.
- GLAM-003: framing — leading blank line (except `pink`), document
  margin, blank line between blocks, trailing newline.
- GLAM-004: ATX and setext headings, styled per theme level.
- GLAM-005: word wrap at word boundaries; `word_wrap=0` disables it.
- GLAM-006: thematic breaks.
- GLAM-007: an empty document renders as a single newline.
- GLAM-008: emoji shortcodes expand only with `emoji=True`.
- GLAM-101: emphasis/strong/strikethrough, incl. intraword `_`.
- GLAM-102: code spans.
- GLAM-103: links (inline, reference, shortcut) render `text (url)`.
- GLAM-104: images render `Image: alt` plus the URL.
- GLAM-105: autolinks — `<uri>`, bare `http(s)://`/`www.`, emails.
- GLAM-106: entity references (named set, decimal, hex).
- GLAM-107: backslash escapes and hard breaks.
- GLAM-108: inline HTML tags are stripped, inner text kept.
- GLAM-109: soft line breaks join with a space.
- GLAM-201: blockquotes, nested and lazy.
- GLAM-202: bullet/ordered lists, nested, loose and tight.
- GLAM-203: GFM task lists.
- GLAM-204: fenced and indented code blocks, highlighted per lexer.
- GLAM-205: GFM tables with alignment and a sized separator line.
- GLAM-206: link reference definitions are consumed, not rendered.
- GLAM-207: HTML blocks drop their tags and keep the text.
- GLAM-301: `highlight_code` lexers: Go, Python, Mojo, JSON, shell,
  Markdown (keywords/strings/comments/numbers recoloured).
- GLAM-302: an unknown code language highlights as plain text.
- GLAM-303: `highlight_code` on `ascii`/`notty` has no ANSI.
- GLAM-304: unknown themes raise in render and highlight alike.
- GLAM-305: `strip_ansi` (re-exported from `tui.style`).
- GLAM-306: `RenderOptions.preserve_new_lines` keeps soft breaks as
  line breaks (glamour `WithPreservedNewLines`, used by glow `-n`).

Simplifications versus upstream (see `render.mojo`): no OSC 8
hyperlinks and no image graphics protocols, foreground-only code
colouring, and the `ascii` bullet/arrow are ASCII (`-`, `->`).
"""

from tui.glamour.block import parse_document
from tui.glamour.render import highlight_lines, render_document
from tui.glamour.styles import known_theme, theme_for
from tui.style.text import strip_ansi as _style_strip_ansi


struct RenderOptions(Copyable, Movable):
    """Options for `render_markdown`.

    `word_wrap=0` means unlimited width (upstream's 0 width disables
    wrapping); `theme` is one of the seven glamour style names;
    `emoji` expands `:shortcode:` glyphs in text.
    """

    var word_wrap: Int
    var theme: String
    var emoji: Bool
    var preserve_new_lines: Bool  # GLAM-306: soft breaks render as breaks

    def __init__(
        out self,
        word_wrap: Int = 80,
        theme: String = "dark",
        emoji: Bool = False,
        preserve_new_lines: Bool = False,
    ):
        self.word_wrap = word_wrap
        self.theme = theme.copy()
        self.emoji = emoji
        self.preserve_new_lines = preserve_new_lines


def strip_ansi(s: String) -> String:
    """Remove ANSI escape sequences (`tui.style`'s strip, GLAM-305)."""
    return _style_strip_ansi(s)


def render_markdown(md: String, opts: RenderOptions) raises -> String:
    """Render Markdown to an ANSI string with a trailing newline."""
    var th = theme_for(opts.theme)
    var blocks = parse_document(md, opts.emoji, opts.preserve_new_lines)
    return render_document(blocks, th, opts.word_wrap)


def render_with_theme(md: String, word_wrap: Int, theme: String) raises -> String:
    """`render_markdown` with bare options (emoji off)."""
    var opts = RenderOptions(word_wrap, theme, False)
    return render_markdown(md, opts)


def highlight_code(code: String, language: String, theme: String) raises -> String:
    """Colour a code snippet with the language's lexer and theme."""
    var th = theme_for(theme)
    var lines = highlight_lines(code, language, th)
    return String("\n").join(lines)
