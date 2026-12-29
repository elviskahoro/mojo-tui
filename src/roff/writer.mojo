"""tui.roff.writer: roff primitives shared by every man-page emitter (D13).

Ports the tag constants and the escape functions of go-md2man v2.0.6
`md2man/roff.go` byte for byte (they are what the cobra doc goldens pin):

- `escape_line` is `escapeSpecialCharsLine`: a leading `'` or `.` on a roff
  text line is prefixed with `\\&` so groff does not read it as a request,
  and every backslash is doubled. The upstream loop re-checks the leading
  character on each iteration (so a line that starts with `.` *and* contains
  a later backslash emits a second `\\&` mid-line); that quirk is reproduced
  exactly because the goldens were generated through it.
- `escape_text` is `escapeSpecialChars`: line-wise over `\n`-separated text,
  keeping the final line's newline off.
- `RoffWriter` accumulates a page through the block tags
  (`.nh`, `.TH`, `.SH`, `.SS`, `.PP`, `.EX`/`.EE`) and the font-switch
  escapes (`\\fB..\\fP` strong, `\\fI..\\fP` emphasis, `\\fB..\\fR` code
  span) with go-md2man's exact byte sequences.

mango (muesli/roff, fang's man page) additionally escapes `-` as `\\-`;
go-md2man does not, and the cobra doc goldens show unescaped hyphens, so
hyphen escaping stays off here. The fang task can layer it on top when its
goldens require it (06 §4.3 CLI-045/CLI-046).
"""

# ---------------------------------------------------------------------------
# Block tags (go-md2man roff.go constants)
# ---------------------------------------------------------------------------

comptime TITLE_HEADER = ".TH "
comptime TOP_LEVEL_HEADER = "\n\n.SH "
comptime SECOND_LEVEL_HEADER = "\n.SH "
comptime OTHER_HEADER = "\n.SS "
comptime CR_TAG = "\n"
comptime EMPH_TAG = "\\fI"
comptime EMPH_CLOSE_TAG = "\\fP"
comptime STRONG_TAG = "\\fB"
comptime STRONG_CLOSE_TAG = "\\fP"
comptime BREAK_TAG = "\n.br\n"
comptime PARA_TAG = "\n.PP\n"
comptime CODESPAN_TAG = "\\fB"
comptime CODESPAN_CLOSE_TAG = "\\fR"
comptime CODE_TAG = "\n.EX\n"
comptime CODE_CLOSE_TAG = ".EE\n"
comptime NO_HYPHENATION = ".nh\n"


# ---------------------------------------------------------------------------
# Escaping (go-md2man escapeSpecialChars / escapeSpecialCharsLine)
# ---------------------------------------------------------------------------


@always_inline
def _at(s: String, i: Int) -> UInt8:
    return s.unsafe_ptr()[unsafe_offset=i]


def escape_line(text: String) -> String:
    """`escapeSpecialCharsLine` for one line (with its trailing newline, if
    any, kept). The upstream loop re-checks the leading `.`/`'` on every
    iteration, so a line that starts with `.` *and* holds a later backslash
    emits a second `\\&` mid-line; reproduced byte for byte."""
    var out = String()
    var n = text.byte_length()
    var i: Int = 0
    while i < n:
        # escape initial apostrophe or period (upstream checks text[0] on
        # every outer iteration)
        if n >= 1 and (_at(text, 0) == UInt8(39) or _at(text, 0) == UInt8(46)):
            out += "\\&"
        # directly copy normal characters
        var org = i
        while i < n and _at(text, i) != UInt8(92):
            i += 1
        if i > org:
            out += String(text[byte=org:i])
        # escape a character
        if i >= n:
            break
        out += "\\" + String(text[byte = i : i + 1])
        i += 1
    return out^


def escape_text(text: String) -> String:
    """`escapeSpecialChars`: line-wise over the text (bufio.Scanner with
    ScanLines), keeping every newline: each scanned line gets its newline
    back unless it is the last line of a text that does not end in one."""
    if text == "":
        return ""
    var n_newlines = text.count("\n")
    var lines = text.split("\n")
    var out = String()
    var idx: Int = 0
    for line in lines:
        var dt = String(line)
        if idx < n_newlines:
            idx += 1
            dt += "\n"
        out += escape_line(dt)
    return out^


# ---------------------------------------------------------------------------
# Writer
# ---------------------------------------------------------------------------


struct RoffWriter(Movable):
    """Accumulates one roff page through go-md2man's block tags (D13).

    The higher-level markdown-to-roff structure (title block, sections,
    paragraphs, inline markup) lives in `tui.roff.md2man.render_man_markdown`
    and drives this writer; fang's mango-style page will drive it directly
    (06 §4.3).
    """

    var _buf: String
    var _first_header_done: Bool

    def __init__(out self):
        self._buf = NO_HYPHENATION
        self._first_header_done = False

    # -- structure ---------------------------------------------------------

    def title_header(
        mut self,
        title: String,
        section: String,
        date: String,
        source: String,
        manual: String,
    ):
        """`.TH "T" "S" "D" "SRC" "MAN"` — the first level-1 header."""
        self._buf += (
            TITLE_HEADER
            + '"'
            + title
            + '" "'
            + section
            + '" "'
            + date
            + '" "'
            + source
            + '" "'
            + manual
            + '"'
        )
        self._first_header_done = True

    def section_header(mut self, name: String):
        """A `#` heading: `.TH ` for the very first one, else `\n\n.SH `."""
        if not self._first_header_done:
            # Callers that need the title block go through title_header();
            # a bare first heading still emits .TH so the structure matches.
            self._buf += TITLE_HEADER + name
            self._first_header_done = True
        else:
            self._buf += TOP_LEVEL_HEADER + name

    def sub_section_header(mut self, name: String):
        self._buf += SECOND_LEVEL_HEADER + name

    def minor_section_header(mut self, name: String):
        self._buf += OTHER_HEADER + name

    def paragraph_break(mut self):
        self._buf += PARA_TAG

    def newline(mut self):
        self._buf += CR_TAG

    def hard_break(mut self):
        self._buf += BREAK_TAG

    def code_block(mut self, content: String):
        """`\\n.EX\\n<escaped content>.EE\\n` (fenced code blocks)."""
        self._buf += CODE_TAG + escape_text(content) + CODE_CLOSE_TAG

    def raw(mut self, s: String):
        self._buf += s

    def take(mut self) -> String:
        var out = self._buf^
        self._buf = String()
        return out

    # -- inline font switches ----------------------------------------------

    def strong_open(mut self):
        self._buf += STRONG_TAG

    def strong_close(mut self):
        self._buf += STRONG_CLOSE_TAG

    def emph_open(mut self):
        self._buf += EMPH_TAG

    def emph_close(mut self):
        self._buf += EMPH_CLOSE_TAG

    def codespan_open(mut self):
        self._buf += CODESPAN_TAG

    def codespan_close(mut self):
        self._buf += CODESPAN_CLOSE_TAG

    def escaped_text(mut self, text: String):
        self._buf += escape_text(text)


# ---------------------------------------------------------------------------
# Inline helpers (pure functions, for emitters that build strings directly)
# ---------------------------------------------------------------------------


def roff_strong(text: String) -> String:
    """`**text**` as emitted inline: `\\fBtext\\fP`."""
    return STRONG_TAG + text + STRONG_CLOSE_TAG


def roff_emph(text: String) -> String:
    return EMPH_TAG + text + EMPH_CLOSE_TAG


def roff_codespan(text: String) -> String:
    """A code span renders bold with the `\\fR` restore go-md2man uses."""
    return CODESPAN_TAG + text + CODESPAN_CLOSE_TAG
