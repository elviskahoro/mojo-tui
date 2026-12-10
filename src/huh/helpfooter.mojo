"""tui.huh.helpfooter: the short-help line shown under a field (FORM-047,
089, 098, 122, 144, 150).

Built from the default key map (`tui.huh.keymap`): each field kind lists its
bindings in upstream `KeyBinds()` order; position and mode decide which are
enabled, and the enabled ones render as `key desc` joined with ` • `.
"""

from tui.bubbles.key import Binding
from tui.huh.keymap import KeyMap, new_default_keymap
from tui.term.cellwidth import cell_width

comptime HF_NOTE = 0
comptime HF_INPUT = 1
comptime HF_TEXT = 2
comptime HF_SELECT = 3
comptime HF_MULTI = 4
comptime HF_CONFIRM = 5
comptime HF_FILE = 6


struct HelpCtx(Copyable, Movable):
    """Everything that changes which bindings are shown."""

    var first: Bool
    var last: Bool
    var filtering: Bool
    var filter_set: Bool  # a filter text is set but not being edited
    var all_selected: Bool  # multiselect: shows "select none"
    var has_limit: Bool  # multiselect limit > 0 hides select all/none
    var inline: Bool  # select: left/right instead of up/down
    var suggestions: Bool  # input: accept-suggestion binding
    var editor: Bool  # text: external editor binding
    var yes: String
    var no: String
    var filterable: Bool
    var picking: Bool  # filepicker: the file list is open

    def __init__(out self, first: Bool = True, last: Bool = True):
        self.first = first
        self.last = last
        self.filtering = False
        self.filter_set = False
        self.all_selected = False
        self.has_limit = False
        self.inline = False
        self.suggestions = False
        self.editor = True
        self.yes = "Yes"
        self.no = "No"
        self.filterable = True
        self.picking = False


def _h(km: KeyMap, section: String, name: String, on: Bool) -> String:
    if not on:
        return String()
    var b = km.get(section, name)
    var h = b.help()
    return h.key + " " + h.desc


def _join(items: List[String], max_width: Int = 0) -> String:
    """Join with ` • `; when `max_width > 0` stop before the item that would
    overflow and append ` …` (bubbles help short view)."""
    var out = String()
    var total = 0
    for i in items:
        if i == "":
            continue
        var piece = (" • " if total > 0 else "") + i
        var w = cell_width(piece)
        if max_width > 0 and total + w > max_width:
            var tail = " …"
            if total + cell_width(tail) < max_width:
                out += tail
            break
        out += piece
        total += w
    return out^


def help_footer(kind: Int, ctx: HelpCtx, width: Int = 0) -> String:
    var km = new_default_keymap()
    var prev = not ctx.first
    var nxt = not ctx.last
    var sub = ctx.last
    var items = List[String]()
    if kind == HF_NOTE:
        items.append(_h(km, "Note", "Prev", prev))
        items.append(_h(km, "Note", "Submit", sub))
        items.append(_h(km, "Note", "Next", nxt))
    elif kind == HF_INPUT:
        items.append(_h(km, "Input", "AcceptSuggestion", ctx.suggestions))
        items.append(_h(km, "Input", "Prev", prev))
        items.append(_h(km, "Input", "Submit", sub))
        items.append(_h(km, "Input", "Next", nxt))
    elif kind == HF_TEXT:
        items.append(_h(km, "Text", "NewLine", True))
        items.append(_h(km, "Text", "Editor", ctx.editor))
        items.append(_h(km, "Text", "Prev", prev))
        items.append(_h(km, "Text", "Submit", sub))
        items.append(_h(km, "Text", "Next", nxt))
    elif kind == HF_SELECT:
        items.append(_h(km, "Select", "Up", not ctx.inline))
        items.append(_h(km, "Select", "Down", not ctx.inline))
        items.append(_h(km, "Select", "Left", ctx.inline))
        items.append(_h(km, "Select", "Right", ctx.inline))
        items.append(_h(km, "Select", "Filter", ctx.filterable and not ctx.filtering))
        items.append(_h(km, "Select", "SetFilter", ctx.filtering))
        items.append(
            _h(km, "Select", "ClearFilter", ctx.filter_set and not ctx.filtering)
        )
        items.append(_h(km, "Select", "Prev", prev))
        items.append(_h(km, "Select", "Next", nxt))
        items.append(_h(km, "Select", "Submit", sub))
    elif kind == HF_MULTI:
        var nav = not ctx.filtering  # FORM-138: filtering disables these
        items.append(_h(km, "MultiSelect", "Toggle", True))
        items.append(_h(km, "MultiSelect", "Up", True))
        items.append(_h(km, "MultiSelect", "Down", True))
        items.append(
            _h(km, "MultiSelect", "Filter", ctx.filterable and not ctx.filtering)
        )
        items.append(_h(km, "MultiSelect", "SetFilter", ctx.filtering))
        items.append(
            _h(
                km,
                "MultiSelect",
                "ClearFilter",
                ctx.filter_set and not ctx.filtering,
            )
        )
        items.append(_h(km, "MultiSelect", "Prev", prev and nav))
        items.append(_h(km, "MultiSelect", "Submit", sub and nav))
        items.append(_h(km, "MultiSelect", "Next", nxt and nav))
        items.append(
            _h(
                km,
                "MultiSelect",
                "SelectAll",
                not ctx.has_limit and not ctx.all_selected,
            )
        )
        items.append(
            _h(
                km,
                "MultiSelect",
                "SelectNone",
                not ctx.has_limit and ctx.all_selected,
            )
        )
    elif kind == HF_FILE:
        items.append(_h(km, "FilePicker", "Up", ctx.picking))
        items.append(_h(km, "FilePicker", "Down", ctx.picking))
        items.append(_h(km, "FilePicker", "Close", ctx.picking))
        items.append(_h(km, "FilePicker", "Open", True))
        items.append(_h(km, "FilePicker", "Prev", prev))
        items.append(_h(km, "FilePicker", "Next", nxt))
        items.append(_h(km, "FilePicker", "Submit", sub))
    else:  # confirm
        items.append(_h(km, "Confirm", "Toggle", True))
        items.append(_h(km, "Confirm", "Prev", prev))
        items.append(_h(km, "Confirm", "Submit", sub))
        items.append(_h(km, "Confirm", "Next", nxt))
        items.append("y " + ctx.yes)
        if ctx.no != "":
            items.append("n " + ctx.no)
    return _join(items, width)


def _b(km: KeyMap, section: String, name: String, on: Bool) -> Binding:
    """The binding when `on`, else a disabled one (dropped from the list)."""
    var b = km.get(section, name)
    b.set_enabled(on and b.enabled())
    return b^


def _on(km: KeyMap, section: String, name: String, on: Bool) -> Binding:
    """Like `_b` but the binding is enabled by `on` alone (the picker keys
    are disabled in the keymap until the list opens)."""
    var b = km.get(section, name)
    b.set_enabled(on)
    return b^


def _yn(key: String, label: String) -> Binding:
    var keys = List[String]()
    keys.append(key)
    return Binding(keys, key, label, False)


def help_bindings(kind: Int, ctx: HelpCtx) -> List[Binding]:
    """The enabled bindings of `help_footer`, in order, for the styled help."""
    return help_bindings_with(kind, ctx, new_default_keymap())


def help_bindings_with(kind: Int, ctx: HelpCtx, km: KeyMap) -> List[Binding]:
    """`help_bindings` over a caller-supplied key map (FORM-006)."""
    var prev = not ctx.first
    var nxt = not ctx.last
    var sub = ctx.last
    var items = List[Binding]()
    if kind == HF_NOTE:
        items.append(_b(km, "Note", "Prev", prev))
        items.append(_b(km, "Note", "Submit", sub))
        items.append(_b(km, "Note", "Next", nxt))
    elif kind == HF_INPUT:
        items.append(_b(km, "Input", "AcceptSuggestion", ctx.suggestions))
        items.append(_b(km, "Input", "Prev", prev))
        items.append(_b(km, "Input", "Submit", sub))
        items.append(_b(km, "Input", "Next", nxt))
    elif kind == HF_TEXT:
        items.append(_b(km, "Text", "NewLine", True))
        items.append(_b(km, "Text", "Editor", ctx.editor))
        items.append(_b(km, "Text", "Prev", prev))
        items.append(_b(km, "Text", "Submit", sub))
        items.append(_b(km, "Text", "Next", nxt))
    elif kind == HF_SELECT:
        items.append(_b(km, "Select", "Up", not ctx.inline))
        items.append(_b(km, "Select", "Down", not ctx.inline))
        items.append(_b(km, "Select", "Left", ctx.inline))
        items.append(_b(km, "Select", "Right", ctx.inline))
        items.append(_b(km, "Select", "Filter", ctx.filterable and not ctx.filtering))
        items.append(_b(km, "Select", "SetFilter", ctx.filtering))
        items.append(
            _b(km, "Select", "ClearFilter", ctx.filter_set and not ctx.filtering)
        )
        items.append(_b(km, "Select", "Prev", prev))
        items.append(_b(km, "Select", "Next", nxt))
        items.append(_b(km, "Select", "Submit", sub))
    elif kind == HF_MULTI:
        var nav = not ctx.filtering  # FORM-138: filtering disables these
        items.append(_b(km, "MultiSelect", "Toggle", True))
        items.append(_b(km, "MultiSelect", "Up", True))
        items.append(_b(km, "MultiSelect", "Down", True))
        items.append(
            _b(km, "MultiSelect", "Filter", ctx.filterable and not ctx.filtering)
        )
        items.append(_b(km, "MultiSelect", "SetFilter", ctx.filtering))
        items.append(
            _b(
                km,
                "MultiSelect",
                "ClearFilter",
                ctx.filter_set and not ctx.filtering,
            )
        )
        items.append(_b(km, "MultiSelect", "Prev", prev and nav))
        items.append(_b(km, "MultiSelect", "Submit", sub and nav))
        items.append(_b(km, "MultiSelect", "Next", nxt and nav))
        items.append(
            _b(
                km,
                "MultiSelect",
                "SelectAll",
                not ctx.has_limit and not ctx.all_selected,
            )
        )
        items.append(
            _b(
                km,
                "MultiSelect",
                "SelectNone",
                not ctx.has_limit and ctx.all_selected,
            )
        )
    elif kind == HF_FILE:
        items.append(_on(km, "FilePicker", "Up", ctx.picking))
        items.append(_on(km, "FilePicker", "Down", ctx.picking))
        items.append(_on(km, "FilePicker", "Close", ctx.picking))
        items.append(_b(km, "FilePicker", "Open", True))
        items.append(_b(km, "FilePicker", "Prev", prev))
        items.append(_b(km, "FilePicker", "Next", nxt))
        items.append(_b(km, "FilePicker", "Submit", sub))
    else:  # confirm
        items.append(_b(km, "Confirm", "Toggle", True))
        items.append(_b(km, "Confirm", "Prev", prev))
        items.append(_b(km, "Confirm", "Submit", sub))
        items.append(_b(km, "Confirm", "Next", nxt))
        items.append(_yn("y", ctx.yes))
        if ctx.no != "":
            items.append(_yn("n", ctx.no))
    var out = List[Binding]()
    for i in range(len(items)):
        if items[i].enabled():
            out.append(items[i].copy())
    return out^
