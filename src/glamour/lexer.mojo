"""tui.glamour.lexer — the small code lexer set behind a trait (D18).

Upstream glamour delegates code colouring to chroma's 400+ lexers; D18
bounds this port to Go, Python, Mojo, JSON, shell and Markdown behind
one `Lexer` trait (dispatched by kind integer, since cross-module
trait dispatch crashes on Mojo 1.2). A shared scanner classifies
comments, strings, numbers, keywords, type names, builtins, function
names (identifier followed by `(`), and shell variables; anything else
is plain. Unknown languages tokenize as plain text.

Token kinds map to the theme's chroma colours in `render.mojo`:
keyword, comment, string, number, type, function, builtin.
"""

from tui.glamour.ast import _chars, _cp_int, _lower_ascii

comptime LK_PLAIN: Int = 0
comptime LK_KEYWORD: Int = 1
comptime LK_COMMENT: Int = 2
comptime LK_STRING: Int = 3
comptime LK_NUMBER: Int = 4
comptime LK_TYPE: Int = 5
comptime LK_FUNC: Int = 6
comptime LK_BUILTIN: Int = 7

# Lexer kinds for dispatch.
comptime LEX_UNKNOWN: Int = 0
comptime LEX_GO: Int = 1
comptime LEX_PYTHON: Int = 2
comptime LEX_MOJO: Int = 3
comptime LEX_JSON: Int = 4
comptime LEX_SHELL: Int = 5
comptime LEX_MARKDOWN: Int = 6


struct LexToken(Copyable, Movable):
    var kind: Int
    var text: String

    def __init__(out self, kind: Int, text: String):
        self.kind = kind
        self.text = text.copy()


struct LexSpec(Copyable, Movable):
    var line_comment: String
    var block_comment: Bool
    var triple_string: Bool
    var raw_backtick: Bool
    var single_escape: Bool
    var var_token: Bool
    var hash_needs_boundary: Bool
    var keywords: List[String]
    var types: List[String]
    var builtins: List[String]

    def __init__(out self):
        self.line_comment = ""
        self.block_comment = False
        self.triple_string = False
        self.raw_backtick = False
        self.single_escape = True
        self.var_token = False
        self.hash_needs_boundary = False
        self.keywords = List[String]()
        self.types = List[String]()
        self.builtins = List[String]()


trait Lexer(Movable):
    """One code language (D18's small set). `tokenize` is the only
    requirement; the default body returns the code as one plain token."""

    def tokenize(self, code: String) -> List[LexToken]:
        var out = List[LexToken]()
        if code != "":
            out.append(LexToken(LK_PLAIN, code))
        return out^


struct GoLexer(Lexer):
    var _pad: Int

    def __init__(out self):
        self._pad = 0

    def tokenize(self, code: String) -> List[LexToken]:
        return _scan(code, _go_spec())


struct PythonLexer(Lexer):
    var _pad: Int

    def __init__(out self):
        self._pad = 0

    def tokenize(self, code: String) -> List[LexToken]:
        return _scan(code, _python_spec())


struct MojoLexer(Lexer):
    var _pad: Int

    def __init__(out self):
        self._pad = 0

    def tokenize(self, code: String) -> List[LexToken]:
        return _scan(code, _mojo_spec())


struct JsonLexer(Lexer):
    var _pad: Int

    def __init__(out self):
        self._pad = 0

    def tokenize(self, code: String) -> List[LexToken]:
        return _scan(code, _json_spec())


struct ShellLexer(Lexer):
    var _pad: Int

    def __init__(out self):
        self._pad = 0

    def tokenize(self, code: String) -> List[LexToken]:
        return _scan(code, _shell_spec())


struct MarkdownLexer(Lexer):
    var _pad: Int

    def __init__(out self):
        self._pad = 0

    def tokenize(self, code: String) -> List[LexToken]:
        return _scan_markdown(code)


def _words(s: String) -> List[String]:
    var out = List[String]()
    for w in s.split(" "):
        var word = String(w)
        if word != "":
            out.append(word^)
    return out^


def _go_spec() -> LexSpec:
    var sp = LexSpec()
    sp.line_comment = "//"
    sp.block_comment = True
    sp.raw_backtick = True
    sp.keywords = _words(
        "break case chan const continue default defer else fallthrough"
        " for func go goto if import interface map package range return"
        " select struct switch type var"
    )
    sp.types = _words(
        "bool byte complex64 complex128 error float32 float64 int int8"
        " int16 int32 int64 rune string uint uint8 uint16 uint32 uint64"
        " uintptr any"
    )
    sp.builtins = _words(
        "append cap close copy delete imag len make new panic print"
        " println real recover"
    )
    return sp^


def _python_spec() -> LexSpec:
    var sp = LexSpec()
    sp.line_comment = "#"
    sp.triple_string = True
    sp.keywords = _words(
        "False None True and as assert async await break class continue"
        " def del elif else except finally for from global if import in"
        " is lambda nonlocal not or pass raise return try while with yield"
    )
    sp.types = _words(
        "bool bytes bytearray complex dict float frozenset int list object"
        " set str tuple type"
    )
    sp.builtins = _words(
        "abs all any bin chr divmod enumerate filter format hex id input"
        " isinstance iter len map max min next oct open ord pow print"
        " range repr reversed round sorted sum super zip"
    )
    return sp^


def _mojo_spec() -> LexSpec:
    var sp = _python_spec()
    sp.keywords = _words(
        "False None True alias and as assert async await break class"
        " comptime continue def del elif else except finally fn for from"
        " global if import in is lambda let nonlocal not or pass raise"
        " return struct trait try var while with yield"
    )
    sp.types = _words(
        "Bool Float16 Float32 Float64 Int Int8 Int16 Int32 Int64 List"
        " String UInt UInt8 UInt16 UInt32 UInt64 SIMD"
    )
    return sp^


def _json_spec() -> LexSpec:
    var sp = LexSpec()
    sp.keywords = _words("true false null")
    return sp^


def _shell_spec() -> LexSpec:
    var sp = LexSpec()
    sp.line_comment = "#"
    sp.hash_needs_boundary = True
    sp.single_escape = False
    sp.var_token = True
    sp.keywords = _words(
        "if then else elif fi for while until do done case esac function"
        " select in time coproc"
    )
    sp.builtins = _words(
        "alias bg cd command declare echo eval exec exit export false fg"
        " jobs kill local readonly return set shift source test trap"
        " true type typeset umask unset wait printf read"
    )
    return sp^


def _in_list(words: List[String], w: String) -> Bool:
    for x in words:
        if x == w:
            return True
    return False


def _push(mut toks: List[LexToken], kind: Int, text: String):
    """Append a token, coalescing with the previous same-kind token."""
    if text == "":
        return
    if len(toks) > 0:
        var last = toks.pop()
        if last.kind == kind:
            last.text += text
            toks.append(last^)
            return
        toks.append(last^)
    toks.append(LexToken(kind, text))


def _is_ident_start(ch: String) -> Bool:
    if ch == "_":
        return True
    var c = _cp_int(ch)
    return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c >= 0x80


def _is_num_char(ch: String) -> Bool:
    var dc = _cp_int(ch)
    if dc >= 48 and dc <= 57:
        return True
    if dc >= 65 and dc <= 90:
        return True
    if dc >= 97 and dc <= 122:
        return True
    return ch == "_" or ch == "."


def _is_ident_char(ch: String) -> Bool:
    if _is_ident_start(ch):
        return True
    var c = _cp_int(ch)
    return c >= 48 and c <= 57


def _starts_with_at(chs: List[String], i: Int, pat: String) -> Bool:
    var p = _chars(pat)
    if i + len(p) > len(chs):
        return False
    for k in range(len(p)):
        if chs[i + k] != p[k]:
            return False
    return True


def _scan_string(chs: List[String], i: Int, spec: LexSpec) -> Tuple[String, Int]:
    """Consume the string starting at `i`; returns (text, next index)."""
    var n = len(chs)
    var q = chs[i]
    var text = q.copy()
    var j = i + 1
    if spec.triple_string and q != "`":
        var triple = _starts_with_at(chs, i, q + q + q)
        if triple:
            text = q + q + q
            j = i + 3
            while j < n:
                if chs[j] == "\\" and spec.single_escape and j + 1 < n:
                    text += chs[j]
                    text += chs[j + 1]
                    j += 2
                    continue
                if _starts_with_at(chs, j, q + q + q):
                    text += q + q + q
                    return (text^, j + 3)
                text += chs[j]
                j += 1
            return (text^, j)
    var escapes = spec.single_escape or q != "'"
    if q == "`":
        escapes = False
    while j < n:
        var c = chs[j]
        if c == "\n" and q != "`":
            break
        text += c
        j += 1
        if c == q:
            break
        if escapes and c == "\\" and j < n and chs[j] != "\n":
            text += chs[j]
            j += 1
    return (text^, j)


def _scan(code: String, spec: LexSpec) -> List[LexToken]:
    var chs = _chars(code)
    var n = len(chs)
    var out = List[LexToken]()
    var i = 0
    while i < n:
        var c = chs[i]
        # Whitespace stays plain.
        if c == " " or c == "\t" or c == "\n" or c == "\r":
            _push(out, LK_PLAIN, c)
            i += 1
            continue
        # Line comment.
        if spec.line_comment != "" and _starts_with_at(chs, i, spec.line_comment):
            var take = True
            if spec.hash_needs_boundary:
                if i > 0:
                    var p = chs[i - 1]
                    take = (
                        p == " "
                        or p == "\t"
                        or p == "\n"
                        or p == ";"
                        or p == "|"
                        or p == "&"
                        or p == "("
                    )
            if take:
                var text = String()
                while i < n and chs[i] != "\n":
                    text += chs[i]
                    i += 1
                _push(out, LK_COMMENT, text)
                continue
        # Block comment.
        if spec.block_comment and _starts_with_at(chs, i, "/*"):
            var text = String("/*")
            i += 2
            while i < n:
                if _starts_with_at(chs, i, "*/"):
                    text += "*/"
                    i += 2
                    break
                text += chs[i]
                i += 1
            _push(out, LK_COMMENT, text)
            continue
        # Strings.
        if c == '"' or c == "'" or (c == "`" and spec.raw_backtick):
            var res = _scan_string(chs, i, spec)
            _push(out, LK_STRING, res[0])
            i = res[1]
            continue
        # Shell variables.
        if c == "$" and spec.var_token:
            var text = String("$")
            i += 1
            if i < n and chs[i] == "{":
                text += "{"
                i += 1
                while i < n and chs[i] != "}" and chs[i] != "\n":
                    text += chs[i]
                    i += 1
                if i < n and chs[i] == "}":
                    text += "}"
                    i += 1
            else:
                while i < n and _is_ident_char(chs[i]):
                    text += chs[i]
                    i += 1
            _push(out, LK_TYPE, text)
            continue
        # Numbers.
        var is_num = False
        if _cp_int(c) >= 48 and _cp_int(c) <= 57:
            is_num = True
        elif c == "." and i + 1 < n:
            var d = _cp_int(chs[i + 1])
            if d >= 48 and d <= 57:
                is_num = True
        if is_num:
            var text = String()
            while i < n and _is_num_char(chs[i]):
                text += chs[i]
                i += 1
            _push(out, LK_NUMBER, text)
            continue
        # Identifiers: keyword / type / builtin / call name / plain.
        if _is_ident_start(c):
            var text = String()
            while i < n and _is_ident_char(chs[i]):
                text += chs[i]
                i += 1
            var kind = LK_PLAIN
            if _in_list(spec.keywords, text):
                kind = LK_KEYWORD
            elif _in_list(spec.types, text):
                kind = LK_TYPE
            elif _in_list(spec.builtins, text):
                kind = LK_BUILTIN
            else:
                var k = i
                while k < n and (chs[k] == " " or chs[k] == "\t"):
                    k += 1
                if k < n and chs[k] == "(":
                    kind = LK_FUNC
            _push(out, kind, text)
            continue
        _push(out, LK_PLAIN, c)
        i += 1
    return out^


def _scan_markdown(code: String) -> List[LexToken]:
    """Markdown: heading lines in the keyword colour, inline code
    spans in the string colour, everything else plain (bounded)."""
    var out = List[LexToken]()
    var lines = List[String]()
    for part in code.split("\n"):
        lines.append(String(part))
    for li in range(len(lines)):
        var line = lines[li]
        if li > 0:
            _push(out, LK_PLAIN, "\n")
        var is_heading = False
        var hashes = 0
        var chs0 = _chars(line)
        while hashes < len(chs0) and chs0[hashes] == "#":
            hashes += 1
        if hashes >= 1 and hashes <= 6 and len(chs0) > hashes:
            if chs0[hashes] == " ":
                is_heading = True
        if is_heading:
            _push(out, LK_KEYWORD, line)
            continue
        var chs = _chars(line)
        var n = len(chs)
        var i = 0
        var plain = String()
        while i < n:
            if chs[i] == "`":
                var j = i + 1
                while j < n and chs[j] != "`":
                    j += 1
                if j < n:
                    _push(out, LK_PLAIN, plain)
                    plain = String()
                    var span = String()
                    for k in range(i, j + 1):
                        span += chs[k]
                    _push(out, LK_STRING, span)
                    i = j + 1
                    continue
            plain += chs[i]
            i += 1
        _push(out, LK_PLAIN, plain)
    return out^


def lexer_kind(lang: String) -> Int:
    """Lexer kind for an info-string language (first word, casefolded);
    `LEX_UNKNOWN` when the language is outside the small set."""
    var word = String()
    for part in lang.split(" "):
        word = String(part)
        break
    var w = _lower_ascii(String(word.strip()))
    if w == "go" or w == "golang":
        return LEX_GO
    if w == "python" or w == "py" or w == "python3":
        return LEX_PYTHON
    if w == "mojo":
        return LEX_MOJO
    if w == "json" or w == "json5":
        return LEX_JSON
    if w == "shell" or w == "sh" or w == "bash" or w == "zsh" or w == "console":
        return LEX_SHELL
    if w == "markdown" or w == "md":
        return LEX_MARKDOWN
    return LEX_UNKNOWN


def tokenize_code(code: String, language: String) -> List[LexToken]:
    """Tokenize `code` with the language's lexer (plain when unknown)."""
    var kind = lexer_kind(language)
    if kind == LEX_GO:
        return GoLexer().tokenize(code)
    if kind == LEX_PYTHON:
        return PythonLexer().tokenize(code)
    if kind == LEX_MOJO:
        return MojoLexer().tokenize(code)
    if kind == LEX_JSON:
        return JsonLexer().tokenize(code)
    if kind == LEX_SHELL:
        return ShellLexer().tokenize(code)
    if kind == LEX_MARKDOWN:
        return MarkdownLexer().tokenize(code)
    var out = List[LexToken]()
    if code != "":
        out.append(LexToken(LK_PLAIN, code))
    return out^
