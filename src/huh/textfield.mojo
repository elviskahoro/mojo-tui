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
    var focused: Bool

    def __init__(out self, kind: Int = TF_INPUT):
        self.kind = kind
        self.value = String()
        self.err = False
        self.min_len = 0
        self.max_len = 0
        self.char_limit = 0
        self.focused = False

    def _valid(self) -> Bool:
        var n = self.value.count_codepoints()
        if n < self.min_len:
            return False
        return not (self.max_len > 0 and n > self.max_len)

    def validate(mut self):
        self.err = not self._valid()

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
