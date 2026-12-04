"""tui.huh.accessible: accessible-mode prompts (FORM-154 and friends).

Mirrors huh's `internal/accessibility` over a scripted stdin. Output is the
style-stripped transcript; the reader models bufio.Scanner line splitting.
"""


struct LineReader(Copyable, Movable):
    var lines: List[String]
    var pos: Int

    def __init__(out self, stdin: String):
        self.lines = List[String]()
        self.pos = 0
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
    def _trim_cr(s: String) -> String:
        if s.byte_length() > 0 and s.endswith("\r"):
            return String(s[byte = 0 : s.byte_length() - 1])
        return s

    def scan(mut self, mut line: String) -> Bool:
        if self.pos >= len(self.lines):
            return False
        line = self.lines[self.pos]
        self.pos += 1
        return True


comptime CHECK_NONE = 0
comptime CHECK_LIMIT = 1
comptime CHECK_INT = 2
comptime CHECK_BOOL = 3


struct Check(Copyable, Movable):
    """Validator as data: byte limit, int range, bool parse, rejected values."""

    var kind: Int
    var limit: Int
    var low: Int
    var high: Int
    var has_default: Bool
    var reject: List[String]
    var reject_message: String

    def __init__(out self, kind: Int = CHECK_NONE):
        self.kind = kind
        self.limit = 0
        self.low = 0
        self.high = 0
        self.has_default = False
        self.reject = List[String]()
        self.reject_message = String()

    def error(self, input: String) -> String:
        """Empty string when `input` is valid, otherwise the message."""
        if self.kind == CHECK_LIMIT:
            if self.limit > 0 and input.count_codepoints() > self.limit:
                return "Input cannot exceed " + String(self.limit) + " characters"
            for r in self.reject:
                if r == input:
                    return self.reject_message
            return String()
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
) -> String:
    """Input (echo normal) and Text share this transcript."""
    var t = title
    if t.byte_length() == 0:
        t = "Input:"
    var c = Check(CHECK_LIMIT)
    c.limit = char_limit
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
