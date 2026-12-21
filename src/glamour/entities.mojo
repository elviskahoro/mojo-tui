"""tui.glamour.entities — character references and emoji shortcodes.

Bounded tables written for this port (D18): a small named-entity set
plus decimal/hex numeric references (CommonMark: invalid or
out-of-range codepoints become U+FFFD), and a small emoji shortcode
table extending the set `cmd/gum` already uses (`:smile:`, `:heart:`,
`:rocket:`, `:tada:`, `:thumbsup:`, `:fire:`, `:sparkles:`,
`:warning:`).
"""

from tui.glamour.ast import _chars


def _codepoint_str(n: Int) -> String:
    if n <= 0 or n > 0x10FFFF or (n >= 0xD800 and n <= 0xDFFF):
        return "\ufffd"
    return String(Codepoint(unsafe_unchecked_codepoint=UInt32(n)))


def _named_entity(body: String) -> String:
    """Decode a named reference body (without `&`/`;`); "" if unknown."""
    if body == "amp":
        return "&"
    if body == "lt":
        return "<"
    if body == "gt":
        return ">"
    if body == "quot":
        return '"'
    if body == "apos":
        return "'"
    if body == "nbsp":
        return "\u00a0"
    if body == "copy":
        return "\u00a9"
    if body == "reg":
        return "\u00ae"
    if body == "trade":
        return "\u2122"
    if body == "hellip":
        return "\u2026"
    if body == "mdash":
        return "\u2014"
    if body == "ndash":
        return "\u2013"
    if body == "lsquo":
        return "\u2018"
    if body == "rsquo":
        return "\u2019"
    if body == "ldquo":
        return "\u201c"
    if body == "rdquo":
        return "\u201d"
    if body == "laquo":
        return "\u00ab"
    if body == "raquo":
        return "\u00bb"
    if body == "times":
        return "\u00d7"
    if body == "divide":
        return "\u00f7"
    if body == "plusmn":
        return "\u00b1"
    if body == "deg":
        return "\u00b0"
    if body == "micro":
        return "\u00b5"
    if body == "para":
        return "\u00b6"
    if body == "middot":
        return "\u00b7"
    if body == "bull":
        return "\u2022"
    if body == "dagger":
        return "\u2020"
    if body == "permil":
        return "\u2030"
    if body == "prime":
        return "\u2032"
    if body == "Prime":
        return "\u2033"
    if body == "larr":
        return "\u2190"
    if body == "uarr":
        return "\u2191"
    if body == "rarr":
        return "\u2192"
    if body == "darr":
        return "\u2193"
    if body == "harr":
        return "\u2194"
    if body == "hearts":
        return "\u2665"
    if body == "spades":
        return "\u2660"
    if body == "clubs":
        return "\u2663"
    if body == "diams":
        return "\u2666"
    if body == "euro":
        return "\u20ac"
    if body == "pound":
        return "\u00a3"
    if body == "yen":
        return "\u00a5"
    if body == "cent":
        return "\u00a2"
    if body == "sect":
        return "\u00a7"
    if body == "iexcl":
        return "\u00a1"
    if body == "iquest":
        return "\u00bf"
    if body == "szlig":
        return "\u00df"
    if body == "agrave":
        return "\u00e0"
    if body == "egrave":
        return "\u00e8"
    if body == "eacute":
        return "\u00e9"
    if body == "ccedil":
        return "\u00e7"
    if body == "ntilde":
        return "\u00f1"
    if body == "ouml":
        return "\u00f6"
    if body == "uuml":
        return "\u00fc"
    if body == "auml":
        return "\u00e4"
    if body == "aring":
        return "\u00e5"
    if body == "oslash":
        return "\u00f8"
    if body == "ae":
        return "\u00e6"
    if body == "oe":
        return "\u0153"
    return ""


def _hex_val(ch: String) -> Int:
    var c = ch.byte_length()
    if c != 1:
        return -1
    var chs = _chars(ch)
    var v = chs[0]
    if v >= "0" and v <= "9":
        return _cp_int_of(v) - 48
    if v >= "a" and v <= "f":
        return _cp_int_of(v) - 87
    if v >= "A" and v <= "F":
        return _cp_int_of(v) - 55
    return -1


def _cp_int_of(ch: String) -> Int:
    for cp in ch.codepoints():
        return Int(cp)
    return 0


def decode_entity(body: String) -> String:
    """Decode the body of an `&...;` reference; "" when invalid (the
    caller then keeps the source text literal). Numeric references
    always decode (invalid codepoints become U+FFFD), matching
    CommonMark."""
    if body.byte_length() == 0:
        return ""
    var chs = _chars(body)
    if chs[0] == "#":
        if len(chs) >= 2 and (chs[1] == "x" or chs[1] == "X"):
            if len(chs) < 3:
                return "\ufffd"
            var v = 0
            for k in range(2, len(chs)):
                var d = _hex_val(chs[k])
                if d < 0:
                    return ""
                v = v * 16 + d
                if v > 0x10FFFF:
                    return "\ufffd"
            return _codepoint_str(v)
        if len(chs) < 2:
            return "\ufffd"
        var v2 = 0
        for k in range(1, len(chs)):
            var dch = chs[k]
            if dch < "0" or dch > "9":
                return ""
            v2 = v2 * 10 + (_cp_int_of(dch) - 48)
            if v2 > 0x10FFFF:
                return "\ufffd"
        return _codepoint_str(v2)
    return _named_entity(body)


def decode_entities_in(s: String) -> String:
    """Decode every valid `&...;` reference in `s` (link destinations);
    invalid references stay literal."""
    var chs = _chars(s)
    var n = len(chs)
    var out = String()
    var i = 0
    while i < n:
        if chs[i] == "&":
            var j = i + 1
            var scanning = True
            while scanning and j < n and j - i <= 32:
                var cj = chs[j]
                if cj == ";" or cj == "&" or cj == " " or cj == "\n":
                    scanning = False
                else:
                    j += 1
            if j < n and chs[j] == ";" and j > i + 1:
                var dec = decode_entity(_join_range(chs, i + 1, j))
                if dec != "":
                    out += dec
                    i = j + 1
                    continue
        out += chs[i]
        i += 1
    return out^


def _join_range(chs: List[String], a: Int, b: Int) -> String:
    var out = String()
    for k in range(a, b):
        out += chs[k]
    return out^


def emoji_lookup(name: String) -> String:
    """Glyph for a `:name:` shortcode (without colons); "" if unknown.
    The first eight entries are the set `cmd/gum`'s `_emoji` uses."""
    if name == "smile":
        return "\U0001f604"
    if name == "heart":
        return "\u2764\ufe0f"
    if name == "rocket":
        return "\U0001f680"
    if name == "tada":
        return "\U0001f389"
    if name == "thumbsup" or name == "+1":
        return "\U0001f44d"
    if name == "fire":
        return "\U0001f525"
    if name == "sparkles":
        return "\u2728"
    if name == "warning":
        return "\u26a0\ufe0f"
    if name == "white_check_mark" or name == "check":
        return "\u2705"
    if name == "x":
        return "\u274c"
    if name == "star":
        return "\u2b50"
    if name == "thumbsdown" or name == "-1":
        return "\U0001f44e"
    if name == "clap":
        return "\U0001f44f"
    if name == "pray":
        return "\U0001f64f"
    if name == "thinking":
        return "\U0001f914"
    if name == "laughing" or name == "joy":
        return "\U0001f606"
    if name == "eyes":
        return "\U0001f440"
    if name == "wave":
        return "\U0001f44b"
    if name == "ok_hand":
        return "\U0001f44c"
    if name == "point_right":
        return "\U0001f449"
    if name == "point_left":
        return "\U0001f448"
    if name == "bulb":
        return "\U0001f4a1"
    if name == "book":
        return "\U0001f4d6"
    if name == "link":
        return "\U0001f517"
    if name == "lock":
        return "\U0001f512"
    if name == "key":
        return "\U0001f511"
    if name == "bug":
        return "\U0001f41b"
    if name == "wrench":
        return "\U0001f527"
    if name == "gear":
        return "\u2699\ufe0f"
    return ""
