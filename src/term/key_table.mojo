"""tui.term.key_table: the scanner's sequence -> key lookup table
(task W1.3, 00 §4.5: TERM-057, TERM-058).

Port of charmbracelet/ultraviolet `key_table.go` `buildKeysTable` (pinned
a45b7c86) with `useTerminfo` always false: the goldens pin the default
(xterm-derived) table, and terminfo keys are opt-in (TERM-058; the flag and
the terminfo path land with the reader wiring). Upstream is read for
behaviour only.

Table construction order matters and mirrors upstream exactly:

1. C0 controls and G0 specials (legacy flags rename NUL/HT/CR/ESC/DEL),
   VT220 `CSI <n>~` keys (Find/Select flags rename CSI 1~/CSI 4~),
   normal-mode and DECCKM cursor/function keys, keypad keys and function
   keys.
2. URxvt arrows, the `$ ^ @` modifier forms of every tilde key, and the
   URxvt F-key table.
3. The alt pass: every sequence registered again with an `ESC` prefix, alt
   added and the text cleared (this must come after URxvt but before the
   XTerm modifiers, so URxvt keys get alt forms too).
4. XTerm modifiers 1-16 on the CSI letter keys, SS3 keypad keys, tilde keys
   and the modifyOtherKeys fixed set.

Per the goldens (and recorded in docs/spec-corrections.md): F13-F20 are
distinct keys in the default table (`CSI 25~` -> f13 ... `CSI 34~` -> f20,
with no 27/30), and F21+ exist only as terminfo-derived caps, which the
default table does not consult.
"""

from std.collections import Dict, List

from tui.term.decoder import (
    FLAG_CTRL_AT,
    FLAG_CTRL_I,
    FLAG_CTRL_M,
    FLAG_CTRL_OPEN_BRACKET,
    FLAG_BACKSPACE,
    FLAG_FIND,
    FLAG_SELECT,
)
from tui.term.kitty import _csi_tilde_key
from tui.term.key import (
    KeyMod,
    MOD_SHIFT,
    MOD_ALT,
    MOD_CTRL,
    MOD_META,
    KEY_TAB,
    KEY_ENTER,
    KEY_ESCAPE,
    KEY_BACKSPACE,
    KEY_SPACE,
    KEY_DELETE,
    KEY_INSERT,
    KEY_PG_UP,
    KEY_PG_DOWN,
    KEY_HOME,
    KEY_END,
    KEY_FIND,
    KEY_SELECT,
    KEY_UP,
    KEY_DOWN,
    KEY_LEFT,
    KEY_RIGHT,
    KEY_BEGIN,
    KEY_F1,
    KEY_KP_ENTER,
    KEY_KP_EQUAL,
    KEY_KP_MULTIPLY,
    KEY_KP_PLUS,
    KEY_KP_COMMA,
    KEY_KP_MINUS,
    KEY_KP_DECIMAL,
    KEY_KP_DIVIDE,
    Key,
    new_key,
    new_key_mod,
)


comptime KEY_ESC_BYTE = "\x1b"


def _k(code: Int) -> Key:
    return Key(code=code)


def _km(code: Int, mod: Int) -> Key:
    return Key(mod=KeyMod(mod), code=code)


def _csi_tilde_keys(legacy: Int) -> List[Tuple[String, Key]]:
    """The `CSI <n>~` number -> key map (shared by the base table, the URxvt
    modifier forms and the XTerm modifier forms)."""
    var find = _k(KEY_HOME)
    if legacy & FLAG_FIND != 0:
        find = _k(KEY_FIND)
    var sel = _k(KEY_END)
    if legacy & FLAG_SELECT != 0:
        sel = _k(KEY_SELECT)
    var out = List[Tuple[String, Key]]()
    out.append(("1", find^))
    out.append(("2", _k(KEY_INSERT)))
    out.append(("3", _k(KEY_DELETE)))
    out.append(("4", sel^))
    out.append(("5", _k(KEY_PG_UP)))
    out.append(("6", _k(KEY_PG_DOWN)))
    out.append(("7", _k(KEY_HOME)))
    out.append(("8", _k(KEY_END)))
    # There are no 9 and 10 keys (and no 16, 22, 27, 30, 35+). The
    # unmapped numbers are exactly kitty's shared table's gaps.
    var fnums = List[Int]()
    for n in range(11, 35):
        if _csi_tilde_key(n) != 0:
            fnums.append(n)
    for n in fnums:
        out.append((String(n), _k(_csi_tilde_key(n))))
    return out^


def build_keys_table(legacy: Int) -> Dict[String, Key]:
    """Build the default key lookup table for the given legacy flags."""
    var table = Dict[String, Key]()

    # C0 control characters (legacy flags rename the colliding keys).
    var nul = _km(KEY_SPACE, MOD_CTRL)
    if legacy & FLAG_CTRL_AT != 0:
        nul = _km(0x40, MOD_CTRL)
    var tab = _k(KEY_TAB)
    if legacy & FLAG_CTRL_I != 0:
        tab = _km(0x69, MOD_CTRL)
    var enter = _k(KEY_ENTER)
    if legacy & FLAG_CTRL_M != 0:
        enter = _km(0x6D, MOD_CTRL)
    var esc = _k(KEY_ESCAPE)
    if legacy & FLAG_CTRL_OPEN_BRACKET != 0:
        esc = _km(0x5B, MOD_CTRL)
    var del_key = _k(KEY_BACKSPACE)
    if legacy & FLAG_BACKSPACE != 0:
        del_key = _k(KEY_DELETE)

    for i in range(0x00, 0x20):
        if i == 0x00:
            table[chr(i)] = nul.copy()
        elif i == 0x08:
            table[chr(i)] = _km(0x68, MOD_CTRL)
        elif i == 0x09:
            table[chr(i)] = tab.copy()
        elif i == 0x0D:
            table[chr(i)] = enter.copy()
        elif i == 0x1B:
            table[chr(i)] = esc.copy()
        elif i >= 0x01 and i <= 0x1A:
            table[chr(i)] = _km(i + 0x60, MOD_CTRL)
        else:
            table[chr(i)] = _km(i + 0x40, MOD_CTRL)

    # Special keys in G0.
    var sp = _k(KEY_SPACE)
    sp.text = " "
    table[" "] = sp^
    table[chr(0x7F)] = del_key.copy()

    # Shift+tab.
    table[KEY_ESC_BYTE + "[Z"] = _km(KEY_TAB, MOD_SHIFT)

    # VT220 tilde specials (CSI 1~..8~), with the Find/Select renames.
    var find = _k(KEY_HOME)
    if legacy & FLAG_FIND != 0:
        find = _k(KEY_FIND)
    var sel = _k(KEY_END)
    if legacy & FLAG_SELECT != 0:
        sel = _k(KEY_SELECT)
    table[KEY_ESC_BYTE + "[1~"] = find.copy()
    table[KEY_ESC_BYTE + "[2~"] = _k(KEY_INSERT)
    table[KEY_ESC_BYTE + "[3~"] = _k(KEY_DELETE)
    table[KEY_ESC_BYTE + "[4~"] = sel.copy()
    table[KEY_ESC_BYTE + "[5~"] = _k(KEY_PG_UP)
    table[KEY_ESC_BYTE + "[6~"] = _k(KEY_PG_DOWN)
    table[KEY_ESC_BYTE + "[7~"] = _k(KEY_HOME)
    table[KEY_ESC_BYTE + "[8~"] = _k(KEY_END)

    # Normal mode.
    table[KEY_ESC_BYTE + "[A"] = _k(KEY_UP)
    table[KEY_ESC_BYTE + "[B"] = _k(KEY_DOWN)
    table[KEY_ESC_BYTE + "[C"] = _k(KEY_RIGHT)
    table[KEY_ESC_BYTE + "[D"] = _k(KEY_LEFT)
    table[KEY_ESC_BYTE + "[E"] = _k(KEY_BEGIN)
    table[KEY_ESC_BYTE + "[F"] = _k(KEY_END)
    table[KEY_ESC_BYTE + "[H"] = _k(KEY_HOME)
    table[KEY_ESC_BYTE + "[P"] = _k(KEY_F1)
    table[KEY_ESC_BYTE + "[Q"] = _k(KEY_F1 + 1)
    table[KEY_ESC_BYTE + "[R"] = _k(KEY_F1 + 2)
    table[KEY_ESC_BYTE + "[S"] = _k(KEY_F1 + 3)

    # Application Cursor Key Mode (DECCKM).
    table[KEY_ESC_BYTE + "OA"] = _k(KEY_UP)
    table[KEY_ESC_BYTE + "OB"] = _k(KEY_DOWN)
    table[KEY_ESC_BYTE + "OC"] = _k(KEY_RIGHT)
    table[KEY_ESC_BYTE + "OD"] = _k(KEY_LEFT)
    table[KEY_ESC_BYTE + "OE"] = _k(KEY_BEGIN)
    table[KEY_ESC_BYTE + "OF"] = _k(KEY_END)
    table[KEY_ESC_BYTE + "OH"] = _k(KEY_HOME)
    table[KEY_ESC_BYTE + "OP"] = _k(KEY_F1)
    table[KEY_ESC_BYTE + "OQ"] = _k(KEY_F1 + 1)
    table[KEY_ESC_BYTE + "OR"] = _k(KEY_F1 + 2)
    table[KEY_ESC_BYTE + "OS"] = _k(KEY_F1 + 3)

    # Keypad Application Mode (DECKPAM).
    table[KEY_ESC_BYTE + "OM"] = _k(KEY_KP_ENTER)
    table[KEY_ESC_BYTE + "OX"] = _k(KEY_KP_EQUAL)
    table[KEY_ESC_BYTE + "Oj"] = _k(KEY_KP_MULTIPLY)
    table[KEY_ESC_BYTE + "Ok"] = _k(KEY_KP_PLUS)
    table[KEY_ESC_BYTE + "Ol"] = _k(KEY_KP_COMMA)
    table[KEY_ESC_BYTE + "Om"] = _k(KEY_KP_MINUS)
    table[KEY_ESC_BYTE + "On"] = _k(KEY_KP_DECIMAL)
    table[KEY_ESC_BYTE + "Oo"] = _k(KEY_KP_DIVIDE)
    for n in range(10):
        table[KEY_ESC_BYTE + "O" + chr(0x70 + n)] = _k(KEY_KP_MULTIPLY + 6 + n)

    # Function keys (CSI 11~..CSI 34~; the tilde numbers with no key are
    # simply absent).
    var fnums = List[Int]()
    for n in range(11, 35):
        if _csi_tilde_key(n) != 0:
            fnums.append(n)
    for n in fnums:
        table[KEY_ESC_BYTE + "[" + String(n) + "~"] = _k(_csi_tilde_key(n))

    # URxvt keys.
    table[KEY_ESC_BYTE + "[a"] = _km(KEY_UP, MOD_SHIFT)
    table[KEY_ESC_BYTE + "[b"] = _km(KEY_DOWN, MOD_SHIFT)
    table[KEY_ESC_BYTE + "[c"] = _km(KEY_RIGHT, MOD_SHIFT)
    table[KEY_ESC_BYTE + "[d"] = _km(KEY_LEFT, MOD_SHIFT)
    table[KEY_ESC_BYTE + "Oa"] = _km(KEY_UP, MOD_CTRL)
    table[KEY_ESC_BYTE + "Ob"] = _km(KEY_DOWN, MOD_CTRL)
    table[KEY_ESC_BYTE + "Oc"] = _km(KEY_RIGHT, MOD_CTRL)
    table[KEY_ESC_BYTE + "Od"] = _km(KEY_LEFT, MOD_CTRL)

    # URxvt modifier CSI ~ keys ($ shift, ^ ctrl, @ ctrl+shift).
    var csi_tilde = _csi_tilde_keys(legacy)
    for item in csi_tilde:
        var num = item[0]
        var base = item[1].copy()
        table[KEY_ESC_BYTE + "[" + num + "$"] = _km(base.code, MOD_SHIFT)
        table[KEY_ESC_BYTE + "[" + num + "^"] = _km(base.code, MOD_CTRL)
        table[KEY_ESC_BYTE + "[" + num + "@"] = _km(base.code, MOD_SHIFT | MOD_CTRL)

    # URxvt F keys (shift + F1-F10 reports F11-F20; only the F11+ numbers
    # get $ and @ forms, exactly like upstream's explicit table).
    for n in fnums:
        var key_code = _csi_tilde_key(n)
        if n >= 23:
            table[KEY_ESC_BYTE + "[" + String(n) + "$"] = _km(key_code, MOD_SHIFT)
        table[KEY_ESC_BYTE + "[" + String(n) + "^"] = _km(key_code, MOD_CTRL)
        if n >= 23:
            table[KEY_ESC_BYTE + "[" + String(n) + "@"] = _km(
                key_code, MOD_SHIFT | MOD_CTRL
            )

    # Alt pass: every sequence so far registered again with an ESC prefix,
    # alt added and the text cleared. Must come after URxvt but before the
    # XTerm modifiers so URxvt keys get alt forms.
    var alt_seqs = List[Tuple[String, Key]]()
    for entry in table.items():
        var key = Key(
            text="",
            mod=KeyMod(entry.value.mod.bits | MOD_ALT),
            code=entry.value.code,
            shifted_code=entry.value.shifted_code,
            base_code=entry.value.base_code,
            is_repeat=entry.value.is_repeat,
        )
        alt_seqs.append((KEY_ESC_BYTE + entry.key, key^))
    for item in alt_seqs:
        table[item[0]] = item[1].copy()

    # XTerm modifiers (offset by 1).
    var modifiers = List[Int]()
    modifiers.append(MOD_SHIFT)
    modifiers.append(MOD_ALT)
    modifiers.append(MOD_SHIFT | MOD_ALT)
    modifiers.append(MOD_CTRL)
    modifiers.append(MOD_SHIFT | MOD_CTRL)
    modifiers.append(MOD_ALT | MOD_CTRL)
    modifiers.append(MOD_SHIFT | MOD_ALT | MOD_CTRL)
    modifiers.append(MOD_META)
    modifiers.append(MOD_META | MOD_SHIFT)
    modifiers.append(MOD_META | MOD_ALT)
    modifiers.append(MOD_META | MOD_SHIFT | MOD_ALT)
    modifiers.append(MOD_META | MOD_CTRL)
    modifiers.append(MOD_META | MOD_SHIFT | MOD_CTRL)
    modifiers.append(MOD_META | MOD_ALT | MOD_CTRL)
    modifiers.append(MOD_META | MOD_SHIFT | MOD_ALT | MOD_CTRL)

    for m in modifiers:
        var xterm_mod = String(m + 1)

        # CSI 1 ; <modifier> <func> — functions always have a leading 1.
        var letters = "ABCDEFHPQRS"
        var letter_codes = List[Int]()
        letter_codes.append(KEY_UP)
        letter_codes.append(KEY_DOWN)
        letter_codes.append(KEY_RIGHT)
        letter_codes.append(KEY_LEFT)
        letter_codes.append(KEY_BEGIN)
        letter_codes.append(KEY_END)
        letter_codes.append(KEY_HOME)
        letter_codes.append(KEY_F1)
        letter_codes.append(KEY_F1 + 1)
        letter_codes.append(KEY_F1 + 2)
        letter_codes.append(KEY_F1 + 3)
        var li = 0
        for c in letters.codepoints():
            table[KEY_ESC_BYTE + "[1;" + xterm_mod + chr(Int(c))] = _km(
                letter_codes[li], m
            )
            li += 1

        # SS3 <modifier> <func>.
        var ss3 = List[Tuple[String, Int]]()
        ss3.append(("M", KEY_KP_ENTER))
        ss3.append(("X", KEY_KP_EQUAL))
        ss3.append(("j", KEY_KP_MULTIPLY))
        ss3.append(("k", KEY_KP_PLUS))
        ss3.append(("l", KEY_KP_COMMA))
        ss3.append(("m", KEY_KP_MINUS))
        ss3.append(("n", KEY_KP_DECIMAL))
        ss3.append(("o", KEY_KP_DIVIDE))
        for n in range(10):
            ss3.append((chr(0x70 + n), KEY_KP_MULTIPLY + 6 + n))
        for item in ss3:
            table[KEY_ESC_BYTE + "O" + xterm_mod + item[0]] = _km(item[1], m)

        # CSI <number> ; <modifier> ~.
        for item in csi_tilde:
            table[KEY_ESC_BYTE + "[" + item[0] + ";" + xterm_mod + "~"] = _km(
                item[1].code, m
            )

        # CSI 27 ; <modifier> ; <code> ~ (modifyOtherKeys fixed set).
        var mok = List[Tuple[Int, Int]]()
        mok.append((8, KEY_BACKSPACE))
        mok.append((9, KEY_TAB))
        mok.append((13, KEY_ENTER))
        mok.append((27, KEY_ESCAPE))
        mok.append((127, KEY_BACKSPACE))
        for item in mok:
            table[
                KEY_ESC_BYTE + "[27;" + xterm_mod + ";" + String(item[0]) + "~"
            ] = _km(item[1], m)

    return table^
