"""tui.huh.form: a key-driven form tying the field states to the navigation
(FORM-013, 083, 096, 105, 109, 137, 148, 149).

Fields are described by `FormField` (a closed kind + its state); `Form.key`
routes one key name ("enter", "tab", "shift+tab", "up", "down", "space",
"ctrl+c", or a printable string) to the focused field and applies the
resulting navigation. Values are exposed as strings (`Form.results`).
"""

from std.os import getenv

from tui.huh.helpfooter import (
    HF_CONFIRM,
    HF_FILE,
    HF_INPUT,
    HF_MULTI,
    HF_NOTE,
    HF_SELECT,
    HF_TEXT,
    HelpCtx,
    help_footer,
)
from tui.huh.screen import (
    group_rows,
    ViewField,
    confirm_lines,
    error_footer,
    filepicker_lines,
    input_lines,
    multiselect_lines,
    note_lines,
    render_screen,
    select_lines,
    text_lines,
    wrap_bp,
    wrap_spaces,
)
from tui.huh.validate import validate_min_length, validate_not_empty
from tui.bubbles.help import Help
from tui.style import Style
from tui.bubbles.cursor import BLINK as CURSOR_BLINK
from tui.bubbles.cursor import HIDE as CURSOR_HIDE
from tui.bubbles.cursor import STATIC as CURSOR_STATIC
from tui.bubbles.textarea import TextArea
from tui.bubbles.textinput import TextInput
from tui.huh.helpfooter import help_bindings_with
from tui.huh.keymap import KeyMap, new_default_keymap
from tui.huh.styled import (
    compose_group,
    confirm_view,
    file_view,
    input_view,
    multiselect_view,
    note_view,
    select_view,
    text_view,
)
from tui.huh.theme import Styles, theme_named
from tui.huh.accessible import (
    LineReader,
    accessible_confirm,
    accessible_filepicker,
    accessible_input,
    accessible_multiselect,
    accessible_note,
    accessible_select,
)
from tui.huh.filepicker import FilePickerState
from tui.term.cellwidth import cell_width
from tui.huh.eval import Eval, hash_bindings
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
    TF_TEXT,
    TextFieldState,
)

comptime FF_NOTE = 0
comptime FF_INPUT = 1
comptime FF_SELECT = 2
comptime FF_MULTI = 3
comptime FF_CONFIRM = 4
comptime FF_TEXT = 5
comptime FF_FILE = 6
comptime FILE_HEIGHT = 13


comptime PO_OUTPUT = 0  # tea.WithOutput(fd)
comptime PO_INPUT = 1  # tea.WithInput(fd)
comptime PO_OTHER = 2  # any other program option, kept by name


struct ProgramOption(Copyable, Movable):
    """FORM-009/010: a closed stand-in for a Bubble Tea program option."""

    var kind: Int
    var fd: Int
    var name: String

    def __init__(out self, kind: Int, fd: Int = -1, name: String = ""):
        self.kind = kind
        self.fd = fd
        self.name = name


struct FormField(Copyable, Movable):
    var kind: Int
    var key: String
    var text: TextFieldState
    var select: SelectState
    var multi: MultiSelectState
    var confirm: ConfirmState
    var title: String
    var description: String
    var prompt: String
    var placeholder: String
    var err_text: String  # message for select/multiselect/confirm validators
    var limit_hint: Int
    var rows: Int  # text field rows
    var dyn_title: String  # `{name}` templates over form bindings (FORM-059)
    var dyn_desc: String
    var dyn_placeholder: String
    var eval_title: Eval
    var eval_desc: Eval
    var eval_placeholder: Eval
    var dyn_options: List[String]  # option templates, `{name}` slots
    var eval_options: Eval
    var fp: FilePickerState
    var allowed_types: List[String]  # filepicker extensions
    var reject_values: List[String]  # filepicker user validator (data)
    var theme: String  # the field's own theme name; the first one set wins
    var loading_ms: Int  # >= 0 while options load: elapsed milliseconds
    var spinner_frame: Int
    var echo_mode: Int  # 0 normal, 1 password, 2 none (FORM-085, 208)
    var height: Int  # select/multiselect field height (0 = natural)
    var line_numbers: Bool  # FORM-093
    var show_cursor_line: Bool  # FORM-247: Text cursor-line style (on)
    var no_filter: Bool  # FORM-139: Filterable(false)
    var inline: Bool  # FORM-087: title, description and input on one row
    var suggestion_list: List[String]  # FORM-074/075: Input suggestions
    var suggestions: Bool  # input shows the accept-suggestion help (FORM-075)

    def __init__(out self, kind: Int, key: String):
        self.kind = kind
        self.key = key
        self.title = String()
        self.description = String()
        self.prompt = "> "
        self.placeholder = String()
        self.err_text = String()
        self.limit_hint = 0
        self.rows = 6
        self.dyn_title = String()
        self.dyn_desc = String()
        self.dyn_placeholder = String()
        self.eval_title = Eval(1)
        self.eval_desc = Eval(2)
        self.eval_placeholder = Eval(3)
        self.dyn_options = List[String]()
        self.eval_options = Eval(4)
        self.height = 0
        self.loading_ms = -1
        self.spinner_frame = 0
        self.echo_mode = 0
        self.fp = FilePickerState.empty()
        self.allowed_types = List[String]()
        self.reject_values = List[String]()
        self.theme = String()
        self.suggestions = False
        self.suggestion_list = List[String]()
        self.inline = False
        self.no_filter = False
        self.line_numbers = False
        self.show_cursor_line = True
        self.text = TextFieldState()
        self.select = SelectState(List[String]())
        self.multi = MultiSelectState(List[String](), List[Bool]())
        self.confirm = ConfirmState()

    @staticmethod
    def input(key: String) -> FormField:
        return FormField(FF_INPUT, key)

    @staticmethod
    def textarea(key: String) -> FormField:
        var f = FormField(FF_TEXT, key)
        f.text = TextFieldState(TF_TEXT)
        return f^

    @staticmethod
    def filepicker(key: String) -> FormField:
        return FormField(FF_FILE, key)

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
        if self.kind == FF_INPUT or self.kind == FF_TEXT or self.kind == FF_FILE:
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
    var titles: List[String]  # group titles
    var theme: String  # form-wide theme name ("" = charm)
    var descriptions: List[String]
    var focus_lost: Bool  # a blocked submit leaves the field blurred
    var accessible: Bool  # FORM-003: TERM=dumb turns accessible mode on
    var show_help: List[Bool]
    var show_errors: List[Bool]
    var on_prefix: String  # multiselect prefixes of the active theme
    var off_prefix: String
    var cursor_prefix: String  # FORM-246: select/multiselect cursor; "> "
    var multi_cursor_prefix: String  # FORM-248: cursor-row prefix ("" = off)
    var bindings: Dict[String, String]
    var binding_order: List[String]
    var width: Int
    var explicit_width: Bool
    var wrap_on: Bool  # set by set_width/window_size (FORM-058)
    var blurred_cursor: Bool  # multiselect cursor shown while blurred
    var keymap: KeyMap  # FORM-001: the default key map
    var program_options: List[ProgramOption]  # FORM-001: stderr output
    var accessible_output: Int  # FORM-009: fd used in accessible mode
    var accessible_input: Int

    def __init__(out self, var groups: List[List[FormField]]):
        var ngs = List[NavGroup]()
        for g in groups:
            var skips = List[Bool]()
            for f in g:
                # FORM-045/157: a lone note is not skippable.
                skips.append(f.kind == FF_NOTE and len(g) > 1)
            var ng = NavGroup(skips)
            for i in range(len(g)):
                ng.keys[i] = g[i].key
            ngs.append(ng^)
        self.hides = List[HideCondition]()
        self.titles = List[String]()
        self.theme = String()
        self.descriptions = List[String]()
        self.show_help = List[Bool]()
        self.show_errors = List[Bool]()
        self.on_prefix = "✓ "
        self.off_prefix = "• "
        self.cursor_prefix = "> "
        self.multi_cursor_prefix = ""
        self.width = 80
        self.wrap_on = False
        self.explicit_width = False
        self.blurred_cursor = True
        self.bindings = Dict[String, String]()
        self.binding_order = List[String]()
        self.accessible = False
        self.focus_lost = False
        self.keymap = new_default_keymap()
        self.program_options = List[ProgramOption]()
        self.program_options.append(ProgramOption(PO_OUTPUT, 2))
        self.accessible_output = 1
        self.accessible_input = 0
        if getenv("TERM") == "dumb":  # FORM-003
            self.width = 80
            self.wrap_on = True
            self.explicit_width = True
            self.accessible = True
        for _ in range(len(groups)):
            self.hides.append(HideCondition())
            self.titles.append(String())
            self.descriptions.append(String())
            self.show_help.append(True)
            self.show_errors.append(True)
        self.groups = groups^
        self.nav = FormNav(ngs^)
        self._sync()
        _ = self.nav.init()

    def set_binding(mut self, name: String, value: String) raises:
        """A named external value that dynamic properties read (FORM-059)."""
        if name not in self.bindings:
            self.binding_order.append(name)
        self.bindings[name] = value
        self._refresh_dynamic()

    def _expand(self, template: String) raises -> String:
        var out = template
        for k in self.binding_order:
            out = out.replace("{" + k + "}", self.bindings[k])
        return out^

    def _refresh_dynamic(mut self) raises:
        """FORM-060..065: recompute a property only when the hash of the
        bindings changed; results are cached per hash."""
        var parts = List[String]()
        for k in self.binding_order:
            parts.append(self.bindings[k])
        var h = hash_bindings(parts)
        for gi in range(len(self.groups)):
            for fi in range(len(self.groups[gi])):
                if self.groups[gi][fi].dyn_title != "":
                    self._refresh_one(gi, fi, 0, h)
                if self.groups[gi][fi].dyn_desc != "":
                    self._refresh_one(gi, fi, 1, h)
                if self.groups[gi][fi].dyn_placeholder != "":
                    self._refresh_one(gi, fi, 2, h)
                if len(self.groups[gi][fi].dyn_options) > 0:
                    self._refresh_options(gi, fi, h)

    def _refresh_options(mut self, gi: Int, fi: Int, h: Int) raises:
        """FORM-069..071: a recomputed option list is applied through the
        same hash gate, then the field re-selects (set_options)."""
        var joined = String()
        var keys = List[String]()
        for t in self.groups[gi][fi].dyn_options:
            var e = self._expand(t)
            keys.append(e)
            joined += e + "\x1f"
        self.groups[gi][fi].eval_options.set_fn()
        if self.groups[gi][fi].eval_options.should_update(h):
            if self.groups[gi][fi].eval_options.begin_update(h):
                _ = self.groups[gi][fi].eval_options.apply(4, h, joined)
            if self.groups[gi][fi].kind == FF_SELECT:
                self.groups[gi][fi].select.set_options(keys)

    def _refresh_one(mut self, gi: Int, fi: Int, which: Int, h: Int) raises:
        var template: String
        if which == 0:
            template = self.groups[gi][fi].dyn_title
        elif which == 1:
            template = self.groups[gi][fi].dyn_desc
        else:
            template = self.groups[gi][fi].dyn_placeholder
        var value = self._expand(template)
        if which == 0:
            self.groups[gi][fi].eval_title.set_fn()
            if self.groups[gi][fi].eval_title.should_update(h):
                if self.groups[gi][fi].eval_title.begin_update(h):
                    _ = self.groups[gi][fi].eval_title.apply(1, h, value)
            self.groups[gi][fi].title = self.groups[gi][fi].eval_title.val
        elif which == 1:
            self.groups[gi][fi].eval_desc.set_fn()
            if self.groups[gi][fi].eval_desc.should_update(h):
                if self.groups[gi][fi].eval_desc.begin_update(h):
                    _ = self.groups[gi][fi].eval_desc.apply(2, h, value)
            self.groups[gi][fi].description = self.groups[gi][fi].eval_desc.val
        else:
            self.groups[gi][fi].eval_placeholder.set_fn()
            if self.groups[gi][fi].eval_placeholder.should_update(h):
                if self.groups[gi][fi].eval_placeholder.begin_update(h):
                    _ = self.groups[gi][fi].eval_placeholder.apply(3, h, value)
            self.groups[gi][fi].placeholder = self.groups[gi][fi].eval_placeholder.val

    def _select_rejects(self, gi: Int, fi: Int) -> List[String]:
        var out = List[String]()
        for r in self.groups[gi][fi].select.reject:
            out.append(self.groups[gi][fi].select.keys[r])
        return out^

    def set_loading(mut self, group: Int, field: Int, elapsed_ms: Int, frame: Int):
        """FORM-063/072/073: options are loading; the spinner shows once more
        than 25 ms have passed. `elapsed_ms < 0` clears the state."""
        self.groups[group][field].loading_ms = elapsed_ms
        self.groups[group][field].spinner_frame = frame

    def run_accessible(
        mut self,
        stdin: String,
        mut out: String,
        has_timeout: Bool = False,
        stdin_is_tty: Bool = False,
    ) -> String:
        """FORM-202..204: ask every field of every group in order (hidden
        groups included), a blank line after each, values written to the
        fields and the results map left empty. Returns the error text."""
        var rd = LineReader(stdin)
        return self.run_accessible_reader(rd, out, has_timeout, stdin_is_tty)

    def run_accessible_reader(
        mut self,
        mut rd: LineReader,
        mut out: String,
        has_timeout: Bool = False,
        stdin_is_tty: Bool = False,
    ) -> String:
        """`run_accessible` over any `LineReader`, including one that pulls
        lines from a terminal."""
        if has_timeout:
            # FORM-022: before any prompt.
            return "timeout is not supported in accessible mode"
        for gi in range(len(self.groups)):
            for fi in range(len(self.groups[gi])):
                var kind = self.groups[gi][fi].kind
                if (
                    kind == FF_INPUT
                    and self.groups[gi][fi].echo_mode != 0
                    and not stdin_is_tty
                ):
                    # FORM-208: password prompts need a terminal.
                    return "password asking needs a tty"
                if kind == FF_NOTE:
                    accessible_note(
                        out, self.groups[gi][fi].title, self.groups[gi][fi].description
                    )
                elif kind == FF_INPUT or kind == FF_TEXT:
                    self.groups[gi][fi].text.value = accessible_input(
                        out,
                        rd,
                        self.groups[gi][fi].title,
                        self.groups[gi][fi].text.value,
                        self.groups[gi][fi].text.char_limit,
                        self.groups[gi][fi].text.min_len,
                        self.groups[gi][fi].text.max_len,
                        kind == FF_TEXT,
                    )
                elif kind == FF_FILE:
                    self.groups[gi][fi].text.value = accessible_filepicker(
                        out,
                        rd,
                        self.groups[gi][fi].title,
                        self.groups[gi][fi].text.value,
                        self.groups[gi][fi].allowed_types,
                        self.groups[gi][fi].reject_values,
                        self.groups[gi][fi].err_text,
                    )
                elif kind == FF_CONFIRM:
                    self.groups[gi][fi].confirm.value = accessible_confirm(
                        out,
                        rd,
                        self.groups[gi][fi].title,
                        self.groups[gi][fi].confirm.value,
                    )
                elif kind == FF_SELECT:
                    var idx = accessible_select(
                        out,
                        rd,
                        self.groups[gi][fi].title,
                        self.groups[gi][fi].select.keys,
                        self.groups[gi][fi].select.value,
                        self._select_rejects(gi, fi),
                        self.groups[gi][fi].err_text,
                    )
                    self.groups[gi][fi].select.value = idx
                    self.groups[gi][fi].select.selected = idx
                elif kind == FF_MULTI:
                    accessible_multiselect(
                        out,
                        rd,
                        self.groups[gi][fi].title,
                        self.groups[gi][fi].multi.keys,
                        self.groups[gi][fi].multi.on,
                        self.groups[gi][fi].multi.limit,
                        self.groups[gi][fi].multi.min_selected,
                        self.groups[gi][fi].err_text,
                    )
                out += "\n"
        return String()

    def set_theme(mut self, name: String):
        """FORM-140 (from the themes goldens): only Charm uses `✓ `/`• `;
        every other theme uses `[•] `/`[ ] `. Base hides the multiselect
        cursor while the field is blurred."""
        if name == "charm":
            self.on_prefix = "✓ "
            self.off_prefix = "• "
        else:
            self.on_prefix = "[•] "
            self.off_prefix = "[ ] "
        self.blurred_cursor = name != "base"

    def set_show_help(mut self, v: Bool):
        """WithShowHelp (FORM-008): passed to every group."""
        for gi in range(len(self.show_help)):
            self.show_help[gi] = v

    def set_show_errors(mut self, v: Bool):
        """WithShowErrors (FORM-008): passed to every group."""
        for gi in range(len(self.show_errors)):
            self.show_errors[gi] = v

    def set_height(mut self, h: Int):
        """WithHeight (FORM-056): the group viewport is `h` minus the header
        rows and the footer row; only select/multiselect fields whose natural
        view is taller than it get a height (the rest stay natural)."""
        for gi in range(len(self.groups)):
            var hdr = 0
            if self.titles[gi] != "":
                hdr += len(self.titles[gi].split("\n"))
            if self.descriptions[gi] != "":
                hdr += len(self.descriptions[gi].split("\n"))
            var vh = h - 1 - hdr
            for fi in range(len(self.groups[gi])):
                var kind = self.groups[gi][fi].kind
                if kind == FF_MULTI:
                    # MultiSelect.WithHeight always sets the viewport.
                    var mh = (1 if self.groups[gi][fi].title != "" else 0) + (
                        1 if self.groups[gi][fi].description != "" else 0
                    )
                    self.groups[gi][fi].multi.height = max(1, vh - mh)
                    continue
                if kind != FF_SELECT:
                    continue
                var nat = self.groups[gi][fi].copy()
                nat.height = 0
                if kind == FF_MULTI:
                    nat.multi.height = 0
                else:
                    nat.select.height = len(nat.select.keys)
                var natural = len(self._field_view(nat, False).lines)
                var title = self.groups[gi][fi].title
                var head = (1 if title != "" else 0) + (
                    1 if self.groups[gi][fi].description != "" else 0
                )
                if natural > vh:
                    if kind == FF_MULTI:
                        self.groups[gi][fi].multi.height = max(1, vh - head)
                    else:
                        self.groups[gi][fi].height = vh
                        self.groups[gi][fi].select.height = max(1, vh - head)
                else:
                    self.groups[gi][fi].height = 0
                    if kind == FF_MULTI:
                        self.groups[gi][fi].multi.height = 0
                    else:
                        self.groups[gi][fi].select.height = len(
                            self.groups[gi][fi].select.keys
                        )

    def set_width(mut self, w: Int):
        """WithWidth (FORM-007): fixes the width; resizes no longer apply."""
        if w > 0:
            self.width = w
            self.wrap_on = True
            self.explicit_width = True

    def window_size(mut self, w: Int, h: Int):
        """FORM-030: a WindowSizeMsg re-flows the form unless the width was
        set explicitly."""
        if not self.explicit_width and w > 0:
            self.width = w
            self.wrap_on = True

    def hide_group(mut self, group: Int):
        """WithHide(true): a constant hide (FORM-038). Hiding the group the
        form starts on moves on to the next visible one (FORM-019)."""
        self.nav.groups[group].hidden = True
        if group == self.nav.index and not self.done():
            _ = self.nav.next_group()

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
        if f.kind == FF_INPUT or f.kind == FF_TEXT:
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

    def _error_message(self, f: FormField) -> String:
        if (f.kind == FF_INPUT or f.kind == FF_TEXT) and f.text.err:
            if f.text.min_len == 1:
                return validate_not_empty("")
            return validate_min_length("", f.text.min_len)
        if self._field_err(f):
            return f.err_text
        return String()

    def _suggestion_for(self, f: FormField) -> String:
        """The first suggestion that extends the typed value, else ""."""
        if f.text.value == "":
            return String()
        for sg in f.suggestion_list:
            if sg.startswith(f.text.value) and sg != f.text.value:
                return sg
        return String()

    def _field_view(self, f: FormField, focused: Bool) -> ViewField:
        var lines: List[String]
        var title = f.title
        var desc = f.description
        if self._field_err(f) and f.kind != FF_INPUT:
            title += " *"
        # FORM-068: a dynamic title/description keeps its row while it is
        # still empty (e.g. loading), so the layout does not jump.
        if title == "" and f.dyn_title != "":
            title = " "
        if desc == "" and f.dyn_desc != "":
            desc = " "
        var inner = self.width - 2 if self.wrap_on else 0
        if inner > 0:
            title = wrap_bp(title, inner)
            desc = wrap_bp(desc, inner)
        if f.kind == FF_INPUT:
            var shown = f.text.value if f.text.value != "" else f.placeholder
            var sug = self._suggestion_for(f)
            if sug != "" and focused and f.echo_mode == 0:
                shown = sug  # the ghost completion reads as the full word
            if f.text.value != "" and f.echo_mode == 1:  # FORM-085
                shown = String()
                for _ in range(f.text.value.count_codepoints()):
                    shown += "*"
            elif f.text.value != "" and f.echo_mode == 2:
                shown = String()
            if f.text.value == "" and f.placeholder != "" and self.width > 0:
                # FORM-088: the input is w - frame - prompt - 1 wide plus
                # the cursor cell; a longer placeholder is clipped.
                var room = self.width - 2 - cell_width(f.prompt)
                var clipped = String()
                var used = 0
                for cp in shown.codepoint_slices():
                    var cw = cell_width(String(cp))
                    if used + cw > room:
                        break
                    clipped += cp
                    used += cw
                shown = clipped
            if f.text.value == "" and f.placeholder != "":
                # Upstream pads a placeholder with a NUL per extra cell of
                # its wide characters (textinput quirk, kept for parity).
                var extra = cell_width(shown) - shown.count_codepoints()
                for _ in range(extra):
                    shown += "\x00"
            lines = input_lines(title, desc, f.prompt, shown, f.inline)
        elif f.kind == FF_TEXT:
            lines = text_lines(
                title,
                f.description,
                f.text.value,
                f.placeholder,
                f.rows,
                (self.width if self.width > 0 else 80) - 2,
                f.line_numbers,
            )
        elif f.kind == FF_FILE:
            if f.fp.picking:
                lines = List[String]()
                if f.title != "":
                    lines.append(f.title)
                if f.description != "" and not f.fp.touched:
                    lines.append(f.description)
                try:
                    lines.extend(f.fp.rows())
                except:
                    pass
                while len(lines) < FILE_HEIGHT:
                    lines.append("")
            else:
                # The description row disappears once the picker was used.
                var fdesc = String() if f.fp.touched else f.description
                lines = filepicker_lines(f.title, fdesc, f.text.value)
        elif (f.kind == FF_SELECT or f.kind == FF_MULTI) and f.loading_ms > 25:
            # The `Line` spinner frames, then `Loading...`, height 10.
            var frames: List[String] = ["|", "/", "-", "\\"]
            lines = List[String]()
            if title != "":
                lines.append(title)
            lines.append(frames[f.spinner_frame % 4] + " Loading...")
            while len(lines) < 10:
                lines.append("")
        elif f.kind == FF_SELECT:
            var skeys = f.select.keys.copy()
            if inner > 0:
                for ki in range(len(skeys)):
                    skeys[ki] = wrap_bp(skeys[ki], inner - 2)
            lines = select_lines(
                title,
                desc,
                skeys,
                f.select.filtered,
                f.select.selected,
                f.select.filtering,
                f.select.filter,
                f.select.offset,
                f.height,
                f.inline,
                not focused,
                self.cursor_prefix,
            )
        elif f.kind == FF_MULTI:
            var mtitle = title
            if not f.multi.filtering and f.multi.filter != "":
                mtitle = title + "/" + f.multi.filter  # FORM-142
            lines = multiselect_lines(
                mtitle,
                f.description,
                f.multi.keys,
                f.multi.filtered,
                f.multi.cursor,
                f.multi.on,
                f.multi.filtering,
                f.multi.filter,
                f.multi.offset,
                f.multi.height,
                self.on_prefix,
                self.off_prefix,
                self.cursor_prefix if (focused or self.blurred_cursor) else "  ",
                self.multi_cursor_prefix,
            )
        elif f.kind == FF_CONFIRM:
            lines = confirm_lines(
                title,
                desc,
                f.confirm.value,
                f.confirm.affirmative,
                f.confirm.negative,
            )
            if inner > 0 and len(lines) > 0:
                # A button row wider than the field wraps at its spaces.
                var last = lines.pop()
                lines.extend(wrap_spaces(last, inner))
        else:
            lines = note_lines(title, desc)
        # Wrapped titles/labels carry newlines: one row per line.
        var rows = List[String]()
        for ln in lines:
            for part in ln.split("\n"):
                rows.append(String(part))
        return ViewField(rows^, focused)

    def _group_fields(self, gi: Int, active: Bool) -> List[ViewField]:
        var fi = self.nav.groups[gi].index
        var out = List[ViewField]()
        for i in range(len(self.groups[gi])):
            var has_focus = active and i == fi and not self.focus_lost
            out.append(self._field_view(self.groups[gi][i], has_focus))
        return out^

    def _plain_footer(self, width: Int) -> String:
        var gi = self.nav.index
        var fi = self.nav.groups[gi].index
        var focused = self.groups[gi][fi].copy()
        var pos = self.nav.position(gi, fi)
        var ctx = HelpCtx(pos.is_first(), pos.is_last())
        var hk = HF_NOTE
        if focused.kind == FF_INPUT:
            hk = HF_INPUT
        elif focused.kind == FF_SELECT:
            hk = HF_SELECT
        elif focused.kind == FF_MULTI:
            hk = HF_MULTI
        elif focused.kind == FF_CONFIRM:
            hk = HF_CONFIRM
        return help_footer(hk, ctx, width)

    def _join_row(self, start: Int, end: Int, gw: Int) -> List[String]:
        """Groups [start, end) side by side at width `gw` each."""
        var gi = self.nav.index
        var all_rows = List[List[String]]()
        var height = 0
        for g in range(start, end):
            var rows = group_rows(self._group_fields(g, g == gi), gw)
            height = max(height, len(rows))
            all_rows.append(rows^)
        var lines = List[String]()
        for r in range(height):
            var line = String()
            for c in range(len(all_rows)):
                line += all_rows[c][r] if r < len(all_rows[c]) else String(" ") * gw
            lines.append(line)
        return lines^

    def view_stack(self, width: Int = 80) -> String:
        """FORM-197: every group stacked, a blank row after each, then the
        selected group's footer."""
        var out = String()
        for g in range(len(self.groups)):
            var rows = self._join_row(g, g + 1, width)
            for i in range(len(rows)):
                # The stacked view renders blank rows without padding.
                if String(rows[i].strip()) == "":
                    rows[i] = String()
            out += String("\n").join(rows) + "\n\n"
        return out + self._plain_footer(width)

    def view_grid(self, grid_rows: Int, columns: Int, width: Int = 80) -> String:
        """FORM-199: the page of rows*columns groups as rows of groups, each
        row followed by a blank row, then the footer."""
        var cols = max(columns, 1)
        var per_page = max(grid_rows, 1) * cols
        var gw = width // cols
        var start = (self.nav.index // per_page) * per_page
        var end = min(start + per_page, len(self.groups))
        var out = String()
        var r = start
        while r < end:
            out += String("\n").join(self._join_row(r, min(r + cols, end), gw)) + "\n\n"
            r += cols
        return out + self._plain_footer(width)

    def view_columns(self, columns: Int, width: Int = 80) -> String:
        """FORM-198 (plain): the page of `columns` groups containing the
        selected one, side by side; header of the selected group, then the
        columns, then its help footer (no blank row between)."""
        var cols = max(columns, 1)
        var gw = width // cols
        var gi = self.nav.index
        var start = (gi // cols) * cols
        var end = min(start + cols, len(self.groups))
        var all_rows = List[List[String]]()
        var height = 0
        for g in range(start, end):
            var rows = group_rows(self._group_fields(g, g == gi), gw)
            height = max(height, len(rows))
            all_rows.append(rows^)
        var lines = List[String]()
        for r in range(height):
            var line = String()
            for c in range(len(all_rows)):
                line += all_rows[c][r] if r < len(all_rows[c]) else String(" ") * gw
            lines.append(line)
        var footer = self._plain_footer(width)
        var out = self.titles[gi] + "\n" if self.titles[gi] != "" else String()
        out += String("\n").join(lines) + "\n" + footer
        return out^

    def _raw_rows(self, gi: Int, fi: Int) -> Int:
        """Content rows of group `gi` (fields plus blank separators)."""
        var n = 0
        for i in range(len(self.groups[gi])):
            if i > 0:
                n += 1
            n += len(self._field_view(self.groups[gi][i], i == fi).lines)
        return n

    def raw_height(self, gi: Int) -> Int:
        """FORM-031: the group's content rows plus its header rows plus its
        footer rows (the help line, or the error message when one shows)."""
        var fi = self.nav.groups[gi].index
        var h = self._raw_rows(gi, fi)
        if self.titles[gi] != "":
            h += len(self.titles[gi].split("\n"))
        if self.descriptions[gi] != "":
            h += len(self.descriptions[gi].split("\n"))
        var err = String()
        for fx in range(len(self.groups[gi])):
            var m = self._error_message(self.groups[gi][fx])
            if m != "":
                err = m
                break
        if err != "":
            if self.show_errors[gi]:
                h += 1
        elif self.show_help[gi]:
            h += 1
        return h

    def _group_height(self) -> Int:
        """FORM-030: every group is as tall as the tallest one."""
        var h = 0
        for gi in range(len(self.groups)):
            h = max(h, self._raw_rows(gi, self.nav.groups[gi].index))
            for f in self.groups[gi]:
                if f.kind == FF_FILE:
                    h = max(h, FILE_HEIGHT)  # the picker's own height
        return h

    def _has_file(self, gi: Int) -> Bool:
        for f in self.groups[gi]:
            if f.kind == FF_FILE:
                return True
        return False

    def view_styled(
        self,
        width: Int = 0,
        height: Int = 0,
        is_dark: Bool = False,
        theme: String = "",
    ) raises -> String:
        """The current group drawn with the Charm theme: coloured field
        blocks, the group header and the styled help. Stripping the colours
        gives the plain `view` for the supported fields."""
        if self.nav.quitting or len(self.groups) == 0:
            return String()
        var wd = self.width if width <= 0 else width
        var th = theme if theme != "" else (self.theme if self.theme != "" else "charm")
        var t = theme_named(th, is_dark)
        var gi = self.nav.index
        var fi = self.nav.groups[gi].index
        var blocks = List[String]()
        for i in range(len(self.groups[gi])):
            var f = self.groups[gi][i].copy()
            var focused = i == fi
            if f.theme != "" and f.theme != th:
                var ft = theme_named(f.theme, is_dark)
                blocks.append(self._styled_block(f, ft, focused, wd))
            else:
                blocks.append(self._styled_block(f, t, focused, wd))
        var zoom = (
            self.groups[gi][fi].kind == FF_FILE and self.groups[gi][fi].fp.picking
        )
        if zoom:
            # Picking zooms the picker to the whole group (FORM-165).
            var only = blocks[fi].copy()
            blocks = List[String]()
            blocks.append(only^)
        var header = String()
        if self.titles[gi] != "":
            header = t.focused.title.render(self.titles[gi])
        if self.descriptions[gi] != "":
            header += ("\n" if header != "" else "") + t.focused.description.render(
                self.descriptions[gi]
            )
        var footer = String()
        var err = String()
        for fx in range(len(self.groups[gi])):
            var m = self._error_message(self.groups[gi][fx])
            if m != "":
                err = m
                break
        if err != "":
            # FORM-052: the group's error replaces the help; it only shows
            # when errors are on.
            if self.show_errors[gi]:
                footer = t.focused.error_message.render(err)
        elif self.show_help[gi]:
            var pos = self.nav.position(gi, fi)
            var ctx = HelpCtx(pos.is_first(), pos.is_last())
            var kind = HF_NOTE
            var fk = self.groups[gi][fi].kind
            ctx.suggestions = fk == FF_INPUT and (
                self.groups[gi][fi].suggestions
                or len(self.groups[gi][fi].suggestion_list) > 0
            )
            if fk == FF_INPUT:
                kind = HF_INPUT
            elif fk == FF_TEXT:
                kind = HF_TEXT
            elif fk == FF_SELECT:
                kind = HF_SELECT
            elif fk == FF_MULTI:
                kind = HF_MULTI
            elif fk == FF_CONFIRM:
                kind = HF_CONFIRM
            elif fk == FF_FILE:
                kind = HF_FILE
                ctx.picking = self.groups[gi][fi].fp.picking
            var hp = Help()
            hp.styles = t.help.copy()
            hp.set_width(wd)
            footer = hp.short_help_view(help_bindings_with(kind, ctx, self.keymap))
        return compose_group(
            header,
            blocks,
            0 if zoom else fi,
            footer,
            wd,
            height,
            self._group_height() if self._has_file(gi) and not zoom else 0,
        )

    def with_keymap(mut self, km: Optional[KeyMap]):
        """FORM-006: `None` changes nothing; otherwise the key map is used by
        every group and field (help footers read it)."""
        if km:
            self.keymap = km.value().copy()

    def with_output(mut self, fd: Int):
        """FORM-009: the accessible-mode output, plus the program option."""
        self.accessible_output = fd
        self.program_options.append(ProgramOption(PO_OUTPUT, fd))

    def with_input(mut self, fd: Int):
        """FORM-009: the accessible-mode input, plus the program option."""
        self.accessible_input = fd
        self.program_options.append(ProgramOption(PO_INPUT, fd))

    def with_program_options(mut self, var opts: List[ProgramOption]):
        """FORM-010: replaces every program option added so far, including the
        default stderr output and those from with_output/with_input."""
        self.program_options = opts^

    def with_theme(mut self, name: String):
        """FORM-004/005: a form-wide theme reaches every field, but a field
        keeps the first theme it received."""
        for gi in range(len(self.groups)):
            for fi in range(len(self.groups[gi])):
                if self.groups[gi][fi].theme == "":
                    self.groups[gi][fi].theme = name
        self.theme = name

    def _styled_block(
        self, f: FormField, t: Styles, focused: Bool, width: Int
    ) raises -> String:
        ref st = t.focused if focused else t.blurred
        if f.kind == FF_INPUT:
            var ti = TextInput()
            ti.placeholder = f.placeholder
            ti.set_value(f.text.value)
            if len(f.suggestion_list) > 0:
                ti.show_suggestions = True
                ti.set_suggestions(f.suggestion_list)
            if focused:
                _ = ti.focus()
            return input_view(st, f.title, f.description, ti, width)
        if f.kind == FF_SELECT:
            return select_view(
                st,
                f.title,
                f.description,
                f.select.keys,
                f.select.selected,
                width,
                f.select.filtering,
                f.select.filter,
            )
        if f.kind == FF_MULTI:
            var head = (1 if f.title != "" else 0) + (1 if f.description != "" else 0)
            var visible = max(1, len(f.multi.keys) - head)
            var start = max(0, f.multi.cursor - visible + 1)
            var keys = List[String]()
            var on = List[Bool]()
            for k in range(start, min(len(f.multi.keys), start + visible)):
                keys.append(f.multi.keys[k])
                on.append(f.multi.on[k])
            return multiselect_view(
                st,
                f.title,
                f.description,
                keys,
                f.multi.cursor - start,
                on,
                width,
                f.multi.filtering,
                f.multi.filter,
            )
        if f.kind == FF_TEXT:
            var ta = TextArea()
            ta.prompt = ""
            ta.show_line_numbers = f.line_numbers
            if not f.show_cursor_line:
                # FORM-247: no cursor-line background on the caret row.
                ta.styles.cursor_line = Style()
                ta.blurred_styles.cursor_line = Style()
            ta.char_limit = 0
            ta.placeholder = f.placeholder
            # FORM-243: field cursor mode reaches the textarea cursor.
            if f.text.cursor_mode == "hide":
                ta.set_cursor_mode(CURSOR_HIDE)
            elif f.text.cursor_mode == "static":
                ta.set_cursor_mode(CURSOR_STATIC)
            else:
                ta.set_cursor_mode(CURSOR_BLINK)
            ta.set_width(width - 2)
            ta.set_height(f.rows)
            ta.insert_string(f.text.value)
            if focused:
                ta.focus()
            return text_view(st, f.title, f.description, ta)
        if f.kind == FF_FILE:
            var fp = f.fp.copy()  # FORM-171: styled goldens keep bubbles defaults
            return file_view(
                st,
                f.title,
                f.description,
                fp,
                f.value() if not f.fp.picking else String(),
                FILE_HEIGHT if f.fp.picking else 0,
                width,
            )
        if f.kind == FF_CONFIRM:
            return confirm_view(
                st,
                f.title,
                f.description,
                f.confirm.affirmative,
                f.confirm.negative,
                f.confirm.value,
                width,
            )
        return note_view(st, f.title, f.description, "", False, width)

    def view(self, width: Int = 0, height: Int = 0) -> String:
        """The plain screen of the current group (FORM-050..055 subset)."""
        # FORM-028: nothing renders once the form is quitting or empty.
        if self.nav.quitting or len(self.groups) == 0:
            return String()
        var wd = self.width if width <= 0 else width
        var gi = self.nav.index
        var fi = self.nav.groups[gi].index
        var fields = List[ViewField]()
        for i in range(len(self.groups[gi])):
            fields.append(
                self._field_view(self.groups[gi][i], i == fi and not self.focus_lost)
            )
        var focused = self.groups[gi][fi].copy()
        var zoom = focused.kind == FF_FILE and focused.fp.picking
        if zoom:
            # Picking zooms the picker to the whole group (FORM-165).
            fields = List[ViewField]()
            fields.append(self._field_view(focused, True))
        var header = self.titles[gi]
        if self.descriptions[gi] != "":
            header += ("\n" if header != "" else "") + self.descriptions[gi]
        var min_rows = 0 if zoom else self._group_height()
        var err = self._error_message(focused)
        if err == "":
            # The group's footer shows the first erroring field's message,
            # also for a blurred field (blur validated it).
            for fx in range(len(self.groups[gi])):
                var m = self._error_message(self.groups[gi][fx])
                if m != "":
                    err = m
                    break
        if err != "":
            # FORM-052: with an error the help is hidden; the error only
            # shows when show_errors is on.
            var msg = error_footer(err) if self.show_errors[gi] else String()
            return render_screen(fields, msg, wd, header, height, self._group_height())
        var pos = self.nav.position(gi, fi)
        var ctx = HelpCtx(pos.is_first(), pos.is_last())
        ctx.filtering = (
            focused.select.filtering if focused.kind
            == FF_SELECT else focused.multi.filtering
        )
        if focused.kind == FF_CONFIRM:
            ctx.yes = focused.confirm.affirmative
            ctx.no = focused.confirm.negative
        ctx.suggestions = focused.kind == FF_INPUT and (
            focused.suggestions or len(focused.suggestion_list) > 0
        )
        if focused.kind == FF_SELECT:
            ctx.filterable = True
            ctx.inline = focused.inline
            ctx.filter_set = focused.select.filter != ""
        ctx.has_limit = focused.kind == FF_MULTI and focused.multi.limit > 0
        if focused.kind == FF_MULTI:
            ctx.all_selected = focused.multi.count() == len(focused.multi.keys)
            ctx.filterable = not focused.no_filter
            ctx.filter_set = focused.multi.filter != ""
        var hk = HF_NOTE
        if focused.kind == FF_INPUT:
            hk = HF_INPUT
        elif focused.kind == FF_TEXT:
            hk = HF_TEXT
        elif focused.kind == FF_FILE:
            hk = HF_FILE
            ctx.picking = focused.fp.picking
        elif focused.kind == FF_SELECT:
            hk = HF_SELECT
        elif focused.kind == FF_MULTI:
            hk = HF_MULTI
        elif focused.kind == FF_CONFIRM:
            hk = HF_CONFIRM
        var hf = help_footer(hk, ctx, wd) if self.show_help[gi] else String()
        return render_screen(fields, hf, wd, header, height, min_rows)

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

    def next_field(mut self):
        """FORM-017: as if the NextField message had been sent."""
        self._go(1)
        self._sync_errors()

    def prev_field(mut self):
        self._go(2)
        self._sync_errors()

    def next_group(mut self):
        """FORM-017: as if the nextGroup message had been sent."""
        self._sync()
        self._refresh_hidden()
        _ = self.nav.next_group()
        self._sync_errors()

    def prev_group(mut self):
        self._sync()
        self._refresh_hidden()
        _ = self.nav.prev_group()
        self._sync_errors()

    def key(mut self, name: String):
        if self.done():
            return
        if name == "ctrl+c":
            self.nav.quit()
            return
        var gi = self.nav.index
        var fi = self.nav.groups[gi].index
        var kind = self.groups[gi][fi].kind
        var effect = 0
        var k = name
        if name == "space" and (kind == FF_INPUT or kind == FF_TEXT):
            k = " "  # the decoder names a plain space `space`; typed, it is a space
        var at_last = self.nav.position(gi, fi).is_last()
        var at_first = self.nav.position(gi, fi).is_first()
        if kind == FF_INPUT or kind == FF_TEXT:
            # Next (`tab`) is disabled on the last field and Prev
            # (`shift+tab`) on the first; only `enter` submits there.
            if k == "tab" and at_last:
                pass
            elif k == "shift+tab" and at_first:
                pass
            elif k == "enter" or k == "tab":
                effect = (
                    1 if self.groups[gi][fi].text.key_next() == TF_NEXT_FIELD else 0
                )
            elif k == "shift+tab":
                effect = (
                    2 if self.groups[gi][fi].text.key_prev() == TF_PREV_FIELD else 0
                )
            elif kind == FF_TEXT and (k == "alt+enter" or k == "ctrl+j"):
                # FORM-097: the NewLine keys insert a line break.
                _ = self.groups[gi][fi].text.type_text("\n")
            elif k == "backspace":
                _ = self.groups[gi][fi].text.backspace()
            elif k == "left" or k == "right" or k == "home" or k == "end":
                pass  # cursor movement is not modelled
            elif kind == FF_INPUT and self.keymap.get(
                "Input", "AcceptSuggestion"
            ).matches(
                k
            ):  # FORM-090
                var sug = self._suggestion_for(self.groups[gi][fi])
                if sug != "":
                    self.groups[gi][fi].text.value = sug
            else:
                _ = self.groups[gi][fi].text.type_text(k)
        elif kind == FF_FILE:
            if self.groups[gi][fi].fp.picking:
                if k == "up":
                    self.groups[gi][fi].fp.up()
                elif k == "down":
                    try:
                        self.groups[gi][fi].fp.down()
                    except:
                        pass
                elif k == "enter":
                    try:
                        if self.groups[gi][fi].fp.enter():
                            self.groups[gi][fi].text.value = self.groups[gi][
                                fi
                            ].fp.selected
                            effect = 1
                    except:
                        pass
                elif k == "esc" or k == "tab":
                    # FORM-167: Close and Next leave picking, then NextField.
                    self.groups[gi][fi].fp.esc()
                    effect = 1
                elif k == "shift+tab":
                    self.groups[gi][fi].fp.esc()
                    effect = 2
            elif k == "enter" or k == "l" or k == "right":
                self.groups[gi][fi].fp.open()  # FORM-166
            elif k == "tab":
                effect = 1
            elif k == "shift+tab":
                effect = 2
        elif kind == FF_SELECT:
            var inl = self.groups[gi][fi].inline
            if self.groups[gi][fi].select.filtering and k == "esc":
                self.groups[gi][fi].select.set_filter()
            elif self.groups[gi][fi].select.filtering and k == "backspace":
                var cur = self.groups[gi][fi].select.filter
                var keep = String()
                var n = cur.count_codepoints()
                var i = 0
                for cp in cur.codepoint_slices():
                    if i < n - 1:
                        keep += cp
                    i += 1
                self.groups[gi][fi].select.set_filter_text(keep)
            elif self.groups[gi][fi].select.filtering and k.count_codepoints() == 1:
                self.groups[gi][fi].select.set_filter_text(
                    self.groups[gi][fi].select.filter + k
                )
            elif k == "esc" and self.groups[gi][fi].select.filter != "":
                self.groups[gi][fi].select.clear_filter()
            elif k == "/" and not self.groups[gi][fi].select.filtering:
                self.groups[gi][fi].select.start_filter()
            elif k == "g" or k == "home":
                self.groups[gi][fi].select.goto_top()
            elif k == "G" or k == "end":
                self.groups[gi][fi].select.goto_bottom()
            elif k == "ctrl+d":
                self.groups[gi][fi].select.half_page_down()
            elif k == "ctrl+u":
                self.groups[gi][fi].select.half_page_up()
            elif k == "up" or (inl and k == "left"):
                self.groups[gi][fi].select.up()
            elif k == "down" or (inl and k == "right"):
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
            elif self.groups[gi][fi].multi.filtering and (k == "esc" or k == "enter"):
                self.groups[gi][fi].multi.filtering = False
            elif self.groups[gi][fi].multi.filtering and k == "backspace":
                var cur = self.groups[gi][fi].multi.filter
                var keep = String()
                var n = cur.count_codepoints()
                var i = 0
                for cp in cur.codepoint_slices():
                    if i < n - 1:
                        keep += cp
                    i += 1
                self.groups[gi][fi].multi.set_filter_text(keep)
            elif self.groups[gi][fi].multi.filtering and k.count_codepoints() == 1:
                self.groups[gi][fi].multi.set_filter_text(
                    self.groups[gi][fi].multi.filter + k
                )
            elif k == "esc" and self.groups[gi][fi].multi.filter != "":
                self.groups[gi][fi].multi.set_filter_text("")
            elif (
                k == "/"
                and not self.groups[gi][fi].no_filter
                and not self.groups[gi][fi].multi.filtering
            ):
                self.groups[gi][fi].multi.filtering = True
            elif k == "space" or k == "x":
                self.groups[gi][fi].multi.toggle()
            elif k == "g" or k == "home":
                self.groups[gi][fi].multi.goto_top()
            elif k == "G" or k == "end":
                self.groups[gi][fi].multi.goto_bottom()
            elif k == "ctrl+d":
                self.groups[gi][fi].multi.half_page_down()
            elif k == "ctrl+u":
                self.groups[gi][fi].multi.half_page_up()
            elif k == "ctrl+a":
                if self.groups[gi][fi].multi.limit == 0:  # FORM-135
                    self.groups[gi][fi].multi.select_all_or_none()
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
        if kind == FF_CONFIRM and effect != 0:
            # FORM-145: leaving a field writes its value and validates.
            self.groups[gi][fi].confirm.blur()
        self._sync_errors()
        self._go(effect)
        self._sync_errors()
        if effect == 1 and not self.done():
            if self.nav.index == gi and self.nav.groups[gi].index == fi:
                # Submitting the last field of a group with an error is
                # blocked; the field has already lost focus (upstream).
                self.focus_lost = self.nav.groups[gi].has_error
            else:
                self.focus_lost = False
        elif effect != 0:
            self.focus_lost = False


comptime ERR_USER_ABORTED = "user aborted"
comptime ERR_TIMEOUT = "timeout"


def run_result(aborted: Bool, interrupted: Bool, killed: Bool, err: String) -> String:
    """FORM-024/026: the error text of a finished `run` ("" = success).
    Abort wins over the context ending (FORM-026), which maps to Timeout;
    any other error gets the `huh: ` prefix."""
    if aborted or interrupted:
        return ERR_USER_ABORTED
    if killed:
        return ERR_TIMEOUT
    if err != "":
        return "huh: " + err
    return String()
