"""tui.bubbles.paginator: pagination model (spec 03 CMP-PAG).

Upstream: charm.land/bubbles/v2 paginator/paginator.go, read for behaviour only.

`update_key` takes the key's string form (what Go's `KeyPressMsg.String()`
yields) so the model does not depend on the tea message union; the runtime
glue forwards key presses to it. Deviations (D6): `per_page < 1` is treated
as 1 (CMP-PAG-004) and `items_on_page`/`slice_bounds` never go negative or
inverted (CMP-PAG-006).
"""

from std.collections import List

from tui.bubbles.key import Binding, matches

comptime ARABIC = 0
comptime DOTS = 1


def format_ints(fmt: String, a: Int, b: Int) raises -> String:
    """Go-style Sprintf for exactly two `%d` verbs (CMP-PAG-010).

    Supports flags `-`, `0`, `+`, space, a width, and `%%`. Any other verb,
    or a format that does not consume both ints in order, raises.
    """
    var out = String()
    var bs = fmt.as_bytes()
    var n = len(bs)
    var args = List[Int]()
    args.append(a)
    args.append(b)
    var used = 0
    var i = 0
    while i < n:
        var c = bs[i]
        if c != 37:  # '%'
            out += chr(Int(c))
            i += 1
            continue
        i += 1
        if i >= n:
            raise Error("paginator: format ends with a bare %")
        var left = False
        var zero = False
        var plus = False
        var space = False
        while i < n and (bs[i] == 45 or bs[i] == 48 or bs[i] == 43 or bs[i] == 32):
            if bs[i] == 45:
                left = True
            elif bs[i] == 48:
                zero = True
            elif bs[i] == 43:
                plus = True
            else:
                space = True
            i += 1
        var width = 0
        while i < n and bs[i] >= 48 and bs[i] <= 57:
            width = width * 10 + Int(bs[i]) - 48
            i += 1
        if i >= n:
            raise Error("paginator: incomplete format verb")
        var verb = bs[i]
        i += 1
        if verb == 37:
            out += "%"
            continue
        if verb != 100:  # 'd'
            raise Error("paginator: unsupported format verb %" + chr(Int(verb)))
        if used >= 2:
            raise Error("paginator: format has more than two %d verbs")
        var v = args[used]
        used += 1
        var digits = String(v if v >= 0 else -v)
        var sign = String()
        if v < 0:
            sign = "-"
        elif plus:
            sign = "+"
        elif space:
            sign = " "
        var body = sign + digits
        var pad = width - body.byte_length()
        if pad > 0:
            if left:
                body += String(" ") * pad
            elif zero:
                body = sign + String("0") * pad + digits
            else:
                body = String(" ") * pad + body.copy()
        out += body
    if used != 2:
        raise Error("paginator: format must contain two %d verbs")
    return out


struct KeyMap(Copyable, Movable):
    var prev_page: Binding
    var next_page: Binding

    def __init__(out self):
        var p = List[String]()
        p.append("pgup")
        p.append("left")
        p.append("h")
        var nx = List[String]()
        nx.append("pgdown")
        nx.append("right")
        nx.append("l")
        self.prev_page = Binding(p)
        self.next_page = Binding(nx)


struct Paginator(Copyable, Movable):
    var type: Int
    var page: Int
    var per_page: Int
    var total_pages: Int
    var active_dot: String
    var inactive_dot: String
    var _arabic_format: String
    var key_map: KeyMap

    def __init__(out self, per_page: Int = 1, total_pages: Int = 1):
        """Defaults per CMP-PAG-001; `WithPerPage`/`WithTotalPages` are the args."""
        self.type = ARABIC
        self.page = 0
        self.per_page = per_page
        self.total_pages = total_pages
        self.active_dot = "•"
        self.inactive_dot = "○"
        self._arabic_format = "%d/%d"
        self.key_map = KeyMap()

    def set_arabic_format(mut self, fmt: String) raises:
        """Validates at assignment time (CMP-PAG-010, Q10)."""
        _ = format_ints(fmt, 1, 1)
        self._arabic_format = fmt

    def arabic_format(self) -> String:
        return self._arabic_format

    def _pp(self) -> Int:
        return self.per_page if self.per_page >= 1 else 1

    def set_total_pages(mut self, items: Int) -> Int:
        """CMP-PAG-003/004."""
        if items < 1:
            return self.total_pages
        var pp = self._pp()
        var n = items // pp
        if items % pp > 0:
            n += 1
        self.total_pages = n
        return n

    def slice_bounds(self, length: Int) -> Tuple[Int, Int]:
        """CMP-PAG-005/006."""
        var pp = self._pp()
        var start = self.page * pp
        var end = start + pp
        if length < end:
            end = length
        if start > end:
            start = end
        return (start, end)

    def items_on_page(self, total_items: Int) -> Int:
        if total_items < 1:
            return 0
        var b = self.slice_bounds(total_items)
        return b[1] - b[0]

    def prev_page_(mut self):
        if self.page > 0:
            self.page -= 1

    def next_page_(mut self):
        if not self.on_last_page():
            self.page += 1

    def on_last_page(self) -> Bool:
        return self.page == self.total_pages - 1

    def on_first_page(self) -> Bool:
        return self.page == 0

    def update_key(mut self, k: String):
        """CMP-PAG-008: NextPage is checked before PrevPage; no command."""
        var nx = List[Binding]()
        nx.append(self.key_map.next_page.copy())
        var pv = List[Binding]()
        pv.append(self.key_map.prev_page.copy())
        if matches(k, nx):
            self.next_page_()
        elif matches(k, pv):
            self.prev_page_()

    def view(self) -> String:
        """CMP-PAG-009."""
        if self.type == DOTS:
            var s = String()
            for i in range(self.total_pages):
                s += self.active_dot if i == self.page else self.inactive_dot
            return s
        try:
            return format_ints(self._arabic_format, self.page + 1, self.total_pages)
        except:
            return String(self.page + 1) + "/" + String(self.total_pages)
