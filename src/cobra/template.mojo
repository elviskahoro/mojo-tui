"""tui.cobra.template: the small template engine for custom help, usage and
version templates (COB-184/185/186, README D9 subset).

Supported: text, `{{with EXPR}}` (rebinds `.` to a string; fields still
resolve from the root), parenthesised sub-pipelines, `printf` (%s only), `{{.Field}}`, `{{if EXPR}}..{{else}}..{{end}}`, `{{- -}}`
trim markers, pipelines (`a | f`), and the functions `trim`, `trimRightSpace`,
`trimTrailingWhitespaces`, `appendIfNotPresent`, `rpad`, `gt`, `eq`, `not`,
`and`, `or`. All values are strings; empty and "false" are falsy.
"""

from std.collections import Dict, List

from tui.cobra.support import rpad


def _is_space(c: String) -> Bool:
    return c == " " or c == "\t" or c == "\n" or c == "\r"


def _trim(s: String) -> String:
    return String(s.strip())


def _trim_right(s: String) -> String:
    var b = s.byte_length()
    var bytes = s.as_bytes()
    var end = b
    while end > 0:
        var c = Int(bytes[end - 1])
        if c == 32 or c == 9 or c == 10 or c == 13 or c == 11 or c == 12:
            end -= 1
        else:
            break
    return String(s[byte=0:end])


def _truthy(s: String) -> Bool:
    return s != "" and s != "false" and s != "0"


def _parse_int(s: String) -> Int:
    try:
        return atol(s)
    except:
        return 0


struct _Tok(Copyable, Movable):
    var is_action: Bool
    var text: String

    def __init__(out self, is_action: Bool, text: String):
        self.is_action = is_action
        self.text = text


def _tokenize(tpl: String) raises -> List[_Tok]:
    var out = List[_Tok]()
    var i = 0
    var n = tpl.byte_length()
    var cur = String()
    var trim_next = False
    while i < n:
        if i + 1 < n and tpl[byte = i : i + 2] == "{{":
            var end = tpl.find("}}", i + 2).or_else(-1)
            if end < 0:
                raise Error("template: unclosed action")
            var act = String(tpl[byte = i + 2 : end])
            var trim_left = act.startswith("- ")
            var trim_right = act.endswith(" -")
            if trim_left:
                var a2 = String(act[byte=2:])
                act = a2
                cur = _trim_right(cur)
            if trim_right:
                var a3 = String(act[byte = 0 : act.byte_length() - 2])
                act = a3
            if cur != "":
                out.append(_Tok(False, cur))
            cur = String()
            out.append(_Tok(True, _trim(act)))
            i = end + 2
            if trim_right:
                # drop following whitespace
                while i < n and _is_space(String(tpl[byte = i : i + 1])):
                    i += 1
            _ = trim_next
        else:
            cur += String(tpl[byte = i : i + 1])
            i += 1
    if cur != "":
        out.append(_Tok(False, cur))
    return out^


def _words(expr: String) -> List[String]:
    """Split on spaces, keeping "quoted strings" and `|` as words."""
    var out = List[String]()
    var cur = String()
    var inq = False
    for cp in expr.codepoint_slices():
        if inq:
            cur += cp
            if cp == '"':
                inq = False
            continue
        if cp == '"':
            inq = True
            cur += cp
        elif cp == " " or cp == "\t" or cp == "\n":
            if cur != "":
                out.append(cur)
                cur = String()
        elif cp == "(" or cp == ")":
            if cur != "":
                out.append(cur)
                cur = String()
            out.append(String(cp))
        else:
            cur += cp
    if cur != "":
        out.append(cur)
    return out^


def _unquote(w: String) -> String:
    if w.byte_length() >= 2 and w.startswith('"') and w.endswith('"'):
        var inner = String(w[byte = 1 : w.byte_length() - 1])
        return inner.replace("\\n", "\n").replace("\\t", "\t").replace('\\"', '"')
    return w


def _term(w: String, vars: Dict[String, String]) raises -> String:
    if w == ".":
        if "." in vars:
            return vars["."]
        raise Error("template: no dot in scope")
    if w.startswith("."):
        var name = String(w[byte=1:])
        if name in vars:
            return vars[name]
        raise Error("template: can't evaluate field " + name)
    if w.startswith('"'):
        return _unquote(w)
    return w


def _call(name: String, args: List[String]) raises -> String:
    if name == "trim":
        return _trim(args[0])
    if name == "trimRightSpace" or name == "trimTrailingWhitespaces":
        return _trim_right(args[0])
    if name == "appendIfNotPresent":
        if args[1] in args[0]:
            return args[0]
        return args[0] + " " + args[1]
    if name == "printf":
        var res = String()
        var k = 1
        var parts = args[0].split("%s")
        for j in range(len(parts)):
            res += String(parts[j])
            if j + 1 < len(parts):
                if k >= len(args):
                    raise Error("template: printf: too few arguments")
                res += args[k]
                k += 1
        return res
    if name == "rpad":
        return rpad(args[0], _parse_int(args[1]))
    if name == "gt":
        return "true" if _parse_int(args[0]) > _parse_int(args[1]) else ""
    if name == "eq":
        return "true" if args[0] == args[1] else ""
    if name == "not":
        return "" if _truthy(args[0]) else "true"
    if name == "and":
        return args[1] if _truthy(args[0]) else args[0]
    if name == "or":
        return args[0] if _truthy(args[0]) else args[1]
    raise Error('template: function "' + name + '" not defined')


def _is_func(w: String) -> Bool:
    if w.startswith(".") or w.startswith('"') or w.byte_length() == 0:
        return False
    var c = Int(w.as_bytes()[0])
    return not (c >= 48 and c <= 57)


def _eval_cmd(
    words: List[String], piped: Optional[String], vars: Dict[String, String]
) raises -> String:
    if len(words) == 0:
        if piped:
            return piped.value()
        raise Error("template: empty command")
    if words[0] != "(" and _is_func(words[0]):
        var args = List[String]()
        var k = 1
        while k < len(words):
            if words[k] == "(":
                var depth = 1
                var inner = String()
                k += 1
                while k < len(words) and depth > 0:
                    if words[k] == "(":
                        depth += 1
                    elif words[k] == ")":
                        depth -= 1
                        if depth == 0:
                            break
                    inner += words[k] + " "
                    k += 1
                if depth != 0:
                    raise Error("template: unclosed left paren")
                args.append(eval_expr(inner, vars))
            else:
                args.append(_term(words[k], vars))
            k += 1
        if piped:
            args.append(piped.value())
        return _call(words[0], args)
    if len(words) == 1:
        return _term(words[0], vars)
    if words[0] == "(" and words[len(words) - 1] == ")":
        var inner = String()
        for k in range(1, len(words) - 1):
            inner += words[k] + " "
        return eval_expr(inner, vars)
    raise Error("template: unexpected arguments after " + words[0])


def eval_expr(expr: String, vars: Dict[String, String]) raises -> String:
    """A pipeline `cmd | cmd ...`."""
    var cur = List[String]()
    var result = Optional[String](None)
    var depth = 0
    for w in _words(expr):
        if w == "(":
            depth += 1
        elif w == ")":
            depth -= 1
        if w == "|" and depth == 0:
            result = Optional[String](_eval_cmd(cur, result, vars))
            cur = List[String]()
        else:
            cur.append(w)
    return _eval_cmd(cur, result, vars)


def _exec(
    toks: List[_Tok],
    mut i: Int,
    vars: Dict[String, String],
    active: Bool,
    mut out: String,
) raises -> String:
    """Run tokens until `else`/`end`; returns which ("else", "end" or "")."""
    while i < len(toks):
        var t = toks[i].copy()
        i += 1
        if not t.is_action:
            if active:
                out += t.text
            continue
        if t.text == "end":
            return "end"
        if t.text == "else":
            return "else"
        if t.text.startswith("if "):
            var cond = active and _truthy(eval_expr(String(t.text[byte=3:]), vars))
            var stop = _exec(toks, i, vars, cond, out)
            if stop == "else":
                var stop2 = _exec(toks, i, vars, active and not cond, out)
                if stop2 != "end":
                    raise Error("template: unexpected EOF")
            elif stop != "end":
                raise Error("template: unexpected EOF")
            continue
        if t.text.startswith("with "):
            var wv = String()
            var ok = False
            if active:
                wv = eval_expr(String(t.text[byte=5:]), vars)
                ok = _truthy(wv)
            var scope = vars.copy()
            scope["."] = wv
            var stop3 = _exec(toks, i, scope, ok, out)
            if stop3 == "else":
                var stop4 = _exec(toks, i, vars, active and not ok, out)
                if stop4 != "end":
                    raise Error("template: unexpected EOF")
            elif stop3 != "end":
                raise Error("template: unexpected EOF")
            continue
        if active:
            out += eval_expr(t.text, vars)
    return ""


def render(tpl: String, vars: Dict[String, String]) raises -> String:
    var toks = _tokenize(tpl)
    var i = 0
    var out = String()
    var stop = _exec(toks, i, vars, True, out)
    if stop != "":
        raise Error("template: unexpected {{" + stop + "}}")
    return out
