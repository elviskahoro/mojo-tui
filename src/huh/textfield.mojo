"""tui.huh.textfield: Input and Text field key handling (FORM-080..101).

Pure state. `kind` selects the Input rules (Prev never validates) or the Text
rules (Prev validates, FORM-096). The validator is data (rune-length bounds).
"""

comptime TF_INPUT = 0
comptime TF_TEXT = 1

comptime TF_NONE = 0
comptime TF_NEXT_FIELD = 1
comptime TF_PREV_FIELD = 2


struct TextFieldState(Copyable, Movable):
    var kind: Int
    var value: String  # the accessor, kept in sync after every key (FORM-082)
    var err: Bool
    var min_len: Int
    var max_len: Int  # 0 = none
    var char_limit: Int  # 0 = none; truncates typed input
    var max_lines: Int  # 0 = none; FORM-242: typed input capped by lines
    var cursor_mode: String  # FORM-243: blink (default), hide or static
    var focused: Bool

    def __init__(out self, kind: Int = TF_INPUT):
        self.kind = kind
        self.value = String()
        self.err = False
        self.min_len = 0
        self.max_len = 0
        self.char_limit = 0
        self.max_lines = 0
        self.cursor_mode = "blink"
        self.focused = False

    def cursor_visible(self) -> Bool:
        """FORM-243: hide never shows the cursor; static always does;
        blink shows it until the first blink message (CMP-CUR-003/008:
        locally that is `focused`, and starts visible)."""
        if self.cursor_mode == "hide":
            return False
        if self.cursor_mode == "static":
            return True
        return self.focused

    def _line_count(self, s: String) -> Int:
        var n = 1
        for cp in s.codepoint_slices():
            if String(cp) == "\n":
                n += 1
        return n

    def _valid(self) -> Bool:
        var n = self.value.count_codepoints()
        if n < self.min_len:
            return False
        return not (self.max_len > 0 and n > self.max_len)

    def validate(mut self):
        self.err = not self._valid()

    def backspace(mut self) -> Int:
        """Delete the last rune; any key clears the error (FORM-083)."""
        self.err = False
        var n = self.value.count_codepoints()
        var keep = String()
        var i = 0
        for cp in self.value.codepoint_slices():
            if i < n - 1:
                keep += cp
            i += 1
        self.value = keep
        return TF_NONE

    def type_text(mut self, s: String) -> Int:
        """A printable key: clears the error and edits the value."""
        self.err = False
        var v = self.value + s
        if self.char_limit > 0:
            var out = String()
            var n = 0
            for cp in v.codepoint_slices():
                if n >= self.char_limit:
                    break
                out += cp
                n += 1
            v = out
        if self.max_lines > 0 and self._line_count(v) > self.max_lines:
            # FORM-242: keep only the first max_lines lines of the edit.
            var kept = String()
            var lines = 1
            for cp in v.codepoint_slices():
                var c = String(cp)
                if c == "\n":
                    if lines >= self.max_lines:
                        break
                    lines += 1
                kept += c
            v = kept
        self.value = v
        return TF_NONE

    def key_prev(mut self) -> Int:
        """FORM-083 (Input never validates) / FORM-096 (Text validates)."""
        self.err = False
        if self.kind == TF_TEXT:
            self.validate()
            if self.err:
                return TF_NONE
        return TF_PREV_FIELD

    def key_next(mut self) -> Int:
        """Next/Submit validate; on error the key is not passed on."""
        self.err = False
        self.validate()
        if self.err:
            return TF_NONE
        return TF_NEXT_FIELD

    def focus(mut self):
        self.focused = True

    def blur(mut self):
        """FORM-084/100: store the value and validate it into `err`."""
        self.focused = False
        self.validate()


# ---------------------------------------------------------------------------
# External editor (FORM-094, FORM-095): the pure parts. Starting the process
# and the temp-file round trip belong to the program loop.
# ---------------------------------------------------------------------------

comptime DEFAULT_EDITOR = "nano"
comptime DEFAULT_EDITOR_EXTENSION = "md"


def get_editor(editor_env: String) -> Tuple[String, List[String]]:
    """`$EDITOR` split on whitespace: first word the command, the rest its
    arguments; nano when unset or blank (huh getEditor)."""
    var words = List[String]()
    for w in editor_env.split():
        words.append(String(w))
    if len(words) == 0:
        return (String(DEFAULT_EDITOR), List[String]())
    var args = List[String]()
    for i in range(1, len(words)):
        args.append(words[i])
    var cmd = words[0]
    return (cmd, args^)


def editor_file_pattern(extension: String) -> String:
    """FORM-094/095: the temp file pattern `*.<ext>` with one leading `.`
    stripped from the extension."""
    var ext = extension
    if extension.startswith("."):
        var tail = String(extension[byte=1:])
        ext = tail
    return "*." + ext


def editor_argv(cmd: String, args: List[String], path: String) -> List[String]:
    """FORM-095: the process line: the command, its arguments, then the
    temp file."""
    var out = List[String]()
    out.append(cmd)
    for a in args:
        out.append(a)
    out.append(path)
    return out^
