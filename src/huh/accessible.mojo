"""tui.huh.accessible: accessible-mode prompts (FORM-154 and friends).

Mirrors huh's `internal/accessibility` over a scripted stdin. Output is the
style-stripped transcript; the reader models bufio.Scanner line splitting.
"""


from std.os.path import exists

from tui.term.tty import poll_fd, read_fd, write_fd

from tui.huh.validate import (
    validate_max_length,
    validate_min_length,
    validate_not_empty,
)


struct LineReader(Copyable, Movable):
    """Scripted lines (a stdin string) or lines pulled from a file descriptor.

    With `fd >= 0` the reader blocks for more input when it runs out of
    lines, and `flush` writes the pending prompt text to `out_fd` first so
    each prompt is visible before its answer is awaited."""

    var lines: List[String]
    var pos: Int
    var fd: Int
    var out_fd: Int
    var eof: Bool

    def __init__(out self, stdin: String):
        self.lines = List[String]()
        self.pos = 0
        self.fd = -1
        self.out_fd = -1
        self.eof = False
        var cur = String()
        var any = False
        for cp in stdin.codepoint_slices():
            any = True
            if cp == "\n":
                self.lines.append(self._trim_cr(cur))
                cur = String()
                any = False
            else:
                cur += cp
        if any:
            self.lines.append(self._trim_cr(cur))

    @staticmethod
    def from_fd(fd: Int, out_fd: Int) -> LineReader:
        """A reader that pulls lines from `fd` and flushes prompts to
        `out_fd` before each wait."""
        var rd = LineReader("")
        rd.fd = fd
        rd.out_fd = out_fd
        return rd^

    @staticmethod
    def _trim_cr(s: String) -> String:
        if s.byte_length() > 0 and s.endswith("\r"):
            return String(s[byte = 0 : s.byte_length() - 1])
        return s

    def flush(self, mut out: String):
        """Write the pending output to `out_fd` (no-op for scripted input)."""
        if self.out_fd >= 0 and out.byte_length() > 0:
            try:
                _ = write_fd(self.out_fd, out)
            except:
                pass
            out = String()

    def _pull(mut self) -> Bool:
        """Block for more input; False at end of input."""
        if self.eof or self.fd < 0:
            return False
        var acc = List[UInt8]()
        try:
            while poll_fd(self.fd, 60000) > 0:
                var got = read_fd(self.fd, acc)
                if got == 0:
                    self.eof = True
                    break
                if acc[len(acc) - 1] == 10:
                    break
        except:
            self.eof = True
        if len(acc) == 0:
            self.eof = True
            return False
        var more = LineReader(String(unsafe_from_utf8=acc))
        for l in more.lines:
            self.lines.append(l)
        return len(more.lines) > 0

    def scan(mut self, mut line: String) -> Bool:
        while self.pos >= len(self.lines):
            if not self._pull():
                return False
        line = self.lines[self.pos]
        self.pos += 1
        return True


comptime CHECK_NONE = 0
comptime CHECK_LIMIT = 1
comptime CHECK_INT = 2
comptime CHECK_BOOL = 3
comptime CHECK_FILE = 4


struct Check(Copyable, Movable):
    """Validator as data: byte limit, int range, bool parse, rejected values."""

    var kind: Int
    var limit: Int
    var low: Int
    var high: Int
    var has_default: Bool
    var reject: List[String]
    var reject_message: String
    var allowed_types: List[String]
    var min_len: Int
    var max_len: Int
    var validator_first: Bool

    def __init__(out self, kind: Int = CHECK_NONE):
        self.kind = kind
        self.limit = 0
        self.low = 0
        self.high = 0
        self.has_default = False
        self.reject = List[String]()
        self.reject_message = String()
        self.allowed_types = List[String]()
        self.min_len = 0
        self.max_len = 0
        self.validator_first = False

    def _file_error(self, input: String) -> String:
        """FORM-172: opens, then allowed types, then the user validator."""
        if input.byte_length() == 0 or not exists(input):
            return "not a file"
        var ok = len(self.allowed_types) == 0
        for ext in self.allowed_types:
            if input.endswith(ext):
                ok = True
                break
        if not ok:
            return "cannot select: " + input
        for r in self.reject:
            if r == input:
                return self.reject_message
        return String()

    def error(self, input: String) -> String:
        """Empty string when `input` is valid, otherwise the message."""
        if self.kind == CHECK_FILE:
            return self._file_error(input)
        if self.kind == CHECK_LIMIT:
            var limit_msg = String()
            if self.limit > 0 and input.count_codepoints() > self.limit:
                limit_msg = "Input cannot exceed " + String(self.limit) + " characters"
            var user_msg = String()
            var n = input.count_codepoints()
            if self.min_len > 0 and n < self.min_len:
                user_msg = validate_min_length(input, self.min_len)
                if self.min_len == 1:
                    user_msg = validate_not_empty(input)
            elif self.max_len > 0 and n > self.max_len:
                user_msg = validate_max_length(input, self.max_len)
            for r in self.reject:
                if r == input:
                    user_msg = self.reject_message
            # FORM-177: Input checks the limit first, Text the validator first.
            if self.validator_first:
                return user_msg if user_msg != "" else limit_msg
            return limit_msg if limit_msg != "" else user_msg
        var t = String(input.strip())
        if self.kind == CHECK_INT:
            if t.byte_length() == 0 and self.has_default:
                return String()
            var ok = False
            if input == t and t.byte_length() > 0:
                try:
                    var v = atol(t)
                    ok = v >= self.low and v <= self.high
                except:
                    ok = False
            if ok:
                return String()
            if self.low == self.high:
                return "Invalid: must be " + String(self.low)
            return (
                "Invalid: must be a number between "
                + String(self.low)
                + " and "
                + String(self.high)
            )
        if self.kind == CHECK_BOOL:
            if t.byte_length() == 0:
                return String()
            var l = t.lower()
            if l == "y" or l == "yes" or l == "n" or l == "no":
                return String()
            return "invalid input. please try again"
        return String()


def prompt_string(
    mut out: String,
    mut rd: LineReader,
    prompt: String,
    default: String,
    check: Check,
) -> String:
    var input = String()
    while True:
        out += prompt
        var line = String()
        rd.flush(out)
        if not rd.scan(line):
            out += "\n"
            break
        input = line
        var err = check.error(input)
        if err.byte_length() > 0:
            out += err + "\n"
            continue
        break
    var t = String(input.strip())
    if t.byte_length() > 0:
        return t
    return default


def prompt_int(
    mut out: String,
    mut rd: LineReader,
    prompt: String,
    low: Int,
    high: Int,
    default: Int,
) -> Int:
    """`default < 0` means no default (indices here are never negative)."""
    var c = Check(CHECK_INT)
    c.low = low
    c.high = high
    c.has_default = default >= 0
    var d = String()
    if default >= 0:
        d = String(default)
    var s = prompt_string(out, rd, prompt, d, c)
    try:
        return atol(s)
    except:
        return 0


def prompt_bool(
    mut out: String, mut rd: LineReader, prompt: String, default: Bool
) -> Bool:
    var d = String("N")
    if default:
        d = "y"
    var s = prompt_string(out, rd, prompt, d, Check(CHECK_BOOL)).lower()
    return s == "y" or s == "yes"


def accessible_confirm(
    mut out: String,
    mut rd: LineReader,
    title: String,
    default: Bool,
) -> Bool:
    var opts = String("[y/N]")
    if default:
        opts = "[Y/n]"
    var t = title
    if t.byte_length() == 0:
        t = "Choose"
    return prompt_bool(out, rd, t + " " + opts + " ", default)


def accessible_input(
    mut out: String,
    mut rd: LineReader,
    title: String,
    default: String,
    char_limit: Int = 0,
    min_len: Int = 0,
    max_len: Int = 0,
    validator_first: Bool = False,
) -> String:
    """Input (echo normal) and Text share this transcript; `validator_first`
    is the Text order (FORM-177)."""
    var t = title
    if t.byte_length() == 0:
        t = "Input:"
    var c = Check(CHECK_LIMIT)
    c.limit = char_limit
    c.min_len = min_len
    c.max_len = max_len
    c.validator_first = validator_first
    return prompt_string(out, rd, t + " ", default, c)


def accessible_note(mut out: String, title: String, description: String):
    if title.byte_length() > 0:
        out += title + "\n"
    if description.byte_length() > 0:
        out += description + "\n"


def accessible_select(
    mut out: String,
    mut rd: LineReader,
    title: String,
    keys: List[String],
    default_index: Int,
    reject: List[String],
    reject_message: String,
) -> Int:
    """Returns the chosen 0-based index. `default_index < 0`: no default."""
    var t = title
    if t.byte_length() == 0:
        t = "Select:"
    out += t + " \n"
    for i in range(len(keys)):
        out += String(i + 1) + ". " + keys[i] + "\n"
    var prompt = "Enter a number between 1 and " + String(len(keys)) + ": "
    if len(keys) == 1:
        prompt = "There is only one option available; enter the number 1:"
    while True:
        var d = -1
        if default_index >= 0:
            d = default_index + 1
        var choice = prompt_int(out, rd, prompt, 1, len(keys), d)
        var bad = False
        for r in reject:
            if r == keys[choice - 1]:
                bad = True
        if bad:
            out += reject_message + "\n\n"
            continue
        return choice - 1


def accessible_multiselect(
    mut out: String,
    mut rd: LineReader,
    title: String,
    keys: List[String],
    mut selected: List[Bool],
    limit: Int,
    min_selected: Int = 0,
    err_text: String = "",
):
    var t = title
    if t.byte_length() == 0:
        t = "Select:"
    out += t + " \n"
    var lim = limit
    if lim == 0:
        lim = len(keys)
    out += "Select up to " + String(lim) + " options.\n"
    while True:
        for i in range(len(keys)):
            var mark = String(" ")
            if selected[i]:
                mark = "✓"
            out += String(i + 1) + ". " + mark + " " + keys[i] + "\n"
        out += "0.   Confirm selection\n"
        var prompt = "Enter a number between 0 and " + String(len(keys)) + ": "
        var choice = prompt_int(out, rd, prompt, 0, len(keys), -1)
        if choice <= 0:
            var n_on = 0
            for s2 in selected:
                if s2:
                    n_on += 1
            if n_on < min_selected:
                out += err_text + "\n"
                continue
            break
        var n = 0
        for s in selected:
            if s:
                n += 1
        if not selected[choice - 1] and limit > 0 and n >= limit:
            out += "You can't select more than " + String(limit) + " options.\n\n"
            continue
        selected[choice - 1] = not selected[choice - 1]
        out += "\n"


comptime FIELD_NOTE = 0
comptime FIELD_INPUT = 1
comptime FIELD_TEXT = 2
comptime FIELD_CONFIRM = 3
comptime FIELD_SELECT = 4
comptime FIELD_MULTISELECT = 5


struct AccessibleField(Copyable, Movable):
    """One field of an accessible run; results are written back in place
    (the accessor stand-in, FORM-204)."""

    var kind: Int
    var title: String
    var description: String
    var keys: List[String]
    var char_limit: Int
    var limit: Int
    var default_index: Int
    var str_value: String
    var bool_value: Bool
    var index_value: Int
    var selected: List[Bool]

    def __init__(out self, kind: Int, title: String = ""):
        self.kind = kind
        self.title = title
        self.description = String()
        self.keys = List[String]()
        self.char_limit = 0
        self.limit = 0
        self.default_index = -1
        self.str_value = String()
        self.bool_value = False
        self.index_value = -1
        self.selected = List[Bool]()


def run_accessible_form(
    mut out: String,
    mut fields: List[AccessibleField],
    stdin: String,
    has_timeout: Bool = False,
) -> String:
    """FORM-202/203: every field of every group in order, a blank line after
    each; hidden groups are still asked. Returns an error message ("" = ok);
    a timeout fails before any prompt (FORM-022)."""
    if has_timeout:
        return "timeout is not supported in accessible mode"
    var rd = LineReader(stdin)
    for i in range(len(fields)):
        var k = fields[i].kind
        if k == FIELD_NOTE:
            accessible_note(out, fields[i].title, fields[i].description)
        elif k == FIELD_INPUT or k == FIELD_TEXT:
            fields[i].str_value = accessible_input(
                out,
                rd,
                fields[i].title,
                fields[i].str_value,
                fields[i].char_limit,
            )
        elif k == FIELD_CONFIRM:
            fields[i].bool_value = accessible_confirm(
                out, rd, fields[i].title, fields[i].bool_value
            )
        elif k == FIELD_SELECT:
            fields[i].index_value = accessible_select(
                out,
                rd,
                fields[i].title,
                fields[i].keys,
                fields[i].default_index,
                List[String](),
                "",
            )
        elif k == FIELD_MULTISELECT:
            while len(fields[i].selected) < len(fields[i].keys):
                fields[i].selected.append(False)
            accessible_multiselect(
                out,
                rd,
                fields[i].title,
                fields[i].keys,
                fields[i].selected,
                fields[i].limit,
            )
        out += "\n"
    return String()


def accessible_filepicker(
    mut out: String,
    mut rd: LineReader,
    title: String,
    default: String,
    allowed_types: List[String],
    reject: List[String],
    reject_message: String,
) -> String:
    var t = title
    if t.byte_length() == 0:
        t = "Choose a file:"
    var c = Check(CHECK_FILE)
    c.allowed_types = allowed_types.copy()
    c.reject = reject.copy()
    c.reject_message = reject_message
    return prompt_string(out, rd, t + " ", default, c)
