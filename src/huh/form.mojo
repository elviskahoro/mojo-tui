"""tui.huh.form: a key-driven form tying the field states to the navigation
(FORM-013, 083, 096, 105, 109, 137, 148, 149).

Fields are described by `FormField` (a closed kind + its state); `Form.key`
routes one key name ("enter", "tab", "shift+tab", "up", "down", "space",
"ctrl+c", or a printable string) to the focused field and applies the
resulting navigation. Values are exposed as strings (`Form.results`).
"""

from tui.huh.multiselect import (
    ConfirmState,
    MS_NEXT_FIELD,
    MS_PREV_FIELD,
    MultiSelectState,
)
from tui.huh.nav import (
    FormNav,
    NAV_NONE,
    NavGroup,
    STATE_NORMAL,
)
from tui.huh.select import (
    SEL_NEXT_FIELD,
    SEL_PREV_FIELD,
    SelectState,
)
from tui.huh.textfield import (
    TF_NEXT_FIELD,
    TF_PREV_FIELD,
    TextFieldState,
)

comptime FF_NOTE = 0
comptime FF_INPUT = 1
comptime FF_SELECT = 2
comptime FF_MULTI = 3
comptime FF_CONFIRM = 4


struct FormField(Copyable, Movable):
    var kind: Int
    var key: String
    var text: TextFieldState
    var select: SelectState
    var multi: MultiSelectState
    var confirm: ConfirmState

    def __init__(out self, kind: Int, key: String):
        self.kind = kind
        self.key = key
        self.text = TextFieldState()
        self.select = SelectState(List[String]())
        self.multi = MultiSelectState(List[String](), List[Bool]())
        self.confirm = ConfirmState()

    @staticmethod
    def input(key: String) -> FormField:
        return FormField(FF_INPUT, key)

    @staticmethod
    def note() -> FormField:
        return FormField(FF_NOTE, "")

    @staticmethod
    def choose(key: String, options: List[String]) -> FormField:
        var f = FormField(FF_SELECT, key)
        f.select = SelectState(options)
        return f^

    @staticmethod
    def multiple(key: String, options: List[String]) -> FormField:
        var f = FormField(FF_MULTI, key)
        f.multi = MultiSelectState(options, List[Bool]())
        return f^

    @staticmethod
    def confirm_field(key: String) -> FormField:
        return FormField(FF_CONFIRM, key)

    def value(self) -> String:
        if self.kind == FF_INPUT:
            return self.text.value
        if self.kind == FF_SELECT:
            if self.select.value >= 0:
                return self.select.keys[self.select.value]
            return String()
        if self.kind == FF_MULTI:
            var parts = List[String]()
            for i in self.multi.values():
                parts.append(self.multi.keys[i])
            return String(",").join(parts)
        if self.kind == FF_CONFIRM:
            return "true" if self.confirm.value else "false"
        return String()


struct HideCondition(Copyable, Movable):
    """Hide funcs as data (FORM-038/039): hide the group while the live value
    of field `key` equals (or, with `negate`, differs from) `value`."""

    var key: String
    var value: String
    var negate: Bool
    var active: Bool

    def __init__(out self):
        self.key = String()
        self.value = String()
        self.negate = False
        self.active = False

    def __init__(out self, key: String, value: String, negate: Bool = False):
        self.key = key
        self.value = value
        self.negate = negate
        self.active = True


struct Form(Movable):
    var groups: List[List[FormField]]
    var nav: FormNav
    var hides: List[HideCondition]

    def __init__(out self, var groups: List[List[FormField]]):
        var ngs = List[NavGroup]()
        for g in groups:
            var skips = List[Bool]()
            for f in g:
                skips.append(f.kind == FF_NOTE)
            var ng = NavGroup(skips)
            for i in range(len(g)):
                ng.keys[i] = g[i].key
            ngs.append(ng^)
        self.hides = List[HideCondition]()
        for _ in range(len(groups)):
            self.hides.append(HideCondition())
        self.groups = groups^
        self.nav = FormNav(ngs^)
        self._sync()
        _ = self.nav.init()

    def set_hide(mut self, group: Int, cond: HideCondition):
        self.hides[group] = HideCondition(cond.key, cond.value, cond.negate)
        self._refresh_hidden()

    def _live_value(self, key: String) -> String:
        for g in self.groups:
            for f in g:
                if f.key == key:
                    return f.value()
        return String()

    def _refresh_hidden(mut self):
        """FORM-039/049: evaluated lazily, right before navigating."""
        for i in range(len(self.hides)):
            if not self.hides[i].active:
                continue
            var same = self._live_value(self.hides[i].key) == self.hides[i].value
            self.nav.groups[i].hidden = (not same) if self.hides[i].negate else same

    def _sync(mut self):
        """Copy field values into the navigation's value slots."""
        for gi in range(len(self.groups)):
            for fi in range(len(self.groups[gi])):
                self.nav.groups[gi].values[fi] = self.groups[gi][fi].value()

    def _field_err(self, f: FormField) -> Bool:
        if f.kind == FF_INPUT:
            return f.text.err
        if f.kind == FF_SELECT:
            return f.select.err
        if f.kind == FF_MULTI:
            return f.multi.err
        if f.kind == FF_CONFIRM:
            return f.confirm.err
        return False

    def _sync_errors(mut self):
        """FORM-033: a group has an error while any of its fields does."""
        for gi in range(len(self.groups)):
            var e = False
            for fi in range(len(self.groups[gi])):
                if self._field_err(self.groups[gi][fi]):
                    e = True
            self.nav.groups[gi].has_error = e

    def errors(self) -> List[String]:
        """FORM-015: keys of the current group's fields that have errors."""
        var out = List[String]()
        if len(self.groups) == 0:
            return out^
        ref g = self.groups[self.nav.index]
        for fi in range(len(g)):
            if self._field_err(g[fi]):
                out.append(g[fi].key)
        return out^

    def done(self) -> Bool:
        return self.nav.state != STATE_NORMAL

    def _go(mut self, effect: Int):
        """effect: 1 next field, 2 prev field."""
        self._sync()
        self._refresh_hidden()
        if effect == 1:
            _ = self.nav.next_field()
        elif effect == 2:
            _ = self.nav.prev_field()

    def key(mut self, k: String):
        if self.done():
            return
        if k == "ctrl+c":
            self.nav.quit()
            return
        var gi = self.nav.index
        var fi = self.nav.groups[gi].index
        var kind = self.groups[gi][fi].kind
        var effect = 0
        if kind == FF_INPUT:
            if k == "enter" or k == "tab":
                effect = (
                    1 if self.groups[gi][fi].text.key_next() == TF_NEXT_FIELD else 0
                )
            elif k == "shift+tab":
                effect = (
                    2 if self.groups[gi][fi].text.key_prev() == TF_PREV_FIELD else 0
                )
            else:
                _ = self.groups[gi][fi].text.type_text(k)
        elif kind == FF_SELECT:
            if k == "up":
                self.groups[gi][fi].select.up()
            elif k == "down":
                self.groups[gi][fi].select.down()
            elif k == "enter" or k == "tab":
                effect = 1 if self.groups[gi][fi].select.next() == SEL_NEXT_FIELD else 0
            elif k == "shift+tab":
                effect = 2 if self.groups[gi][fi].select.prev() == SEL_PREV_FIELD else 0
        elif kind == FF_MULTI:
            if k == "up":
                self.groups[gi][fi].multi.up()
            elif k == "down":
                self.groups[gi][fi].multi.down()
            elif k == "space" or k == "x":
                self.groups[gi][fi].multi.toggle()
            elif k == "enter" or k == "tab":
                effect = 1 if self.groups[gi][fi].multi.next() == MS_NEXT_FIELD else 0
            elif k == "shift+tab":
                effect = 2 if self.groups[gi][fi].multi.prev() == MS_PREV_FIELD else 0
        elif kind == FF_CONFIRM:
            if k == "left" or k == "right" or k == "h" or k == "l":
                self.groups[gi][fi].confirm.toggle()
            elif k == "y" or k == "Y":
                effect = (
                    1 if self.groups[gi][fi].confirm.accept() == MS_NEXT_FIELD else 0
                )
            elif k == "n" or k == "N":
                effect = (
                    1 if self.groups[gi][fi].confirm.reject() == MS_NEXT_FIELD else 0
                )
            elif k == "enter" or k == "tab":
                effect = 1
            elif k == "shift+tab":
                effect = 2
        else:
            effect = 1
        self._sync_errors()
        self._go(effect)
        self._sync_errors()
