"""tui.fang.man: the single roff man page `fang man` prints (CLI-040..046).

Follows the mango-cobra page layout pinned by tests/goldens/fang/man: one
page for the whole tree, nested COMMANDS/OPTIONS blocks, flags sorted by
name (hidden ones included, cobra-created help/version skipped).
"""

from tui.cobra import AppState, CommandId, CommandTree
from tui.cobra.support import FLAG_SET_BY_COBRA_ANNOTATION
from tui.pflag.flagset import FlagRef


def _esc(s: String) -> String:
    """Escape '.' as `\\&.` (roff) for body text."""
    return s.replace(".", "\\&.")


def _flag_label(fr: FlagRef) -> String:
    if fr[].shorthand != "":
        return "--" + fr[].shorthand + " --" + fr[].name
    return "--" + fr[].name


def _flags_block[
    S: AppState
](mut tree: CommandTree[S], id: CommandId, top: Bool) raises -> String:
    var rows = List[FlagRef]()
    for fr in tree.local_flags(id)[].flags():
        if FLAG_SET_BY_COBRA_ANNOTATION in fr[].annotations:
            continue
        rows.append(fr)
    var out = String()
    for i in range(len(rows)):
        var fr = rows[i]
        if top or i > 0:
            out += ".TP\n"
        out += "\\fB" + _flag_label(fr) + "\\fP\n"
        if fr[].usage != "":
            out += _esc(fr[].usage) + "\n"
    return out^


def _has_flags[S: AppState](mut tree: CommandTree[S], id: CommandId) raises -> Bool:
    for fr in tree.local_flags(id)[].flags():
        if FLAG_SET_BY_COBRA_ANNOTATION not in fr[].annotations:
            return True
    return False


def _visible_children[
    S: AppState
](mut tree: CommandTree[S], id: CommandId) -> List[CommandId]:
    var out = List[CommandId]()
    for cid in tree.commands(id):
        if not tree.node(cid)[].cmd.hidden:
            out.append(cid)
    return out^


def _tail(use: String) -> String:
    var parts = use.split(" ", 1)
    if len(parts) < 2:
        return String()
    return String(parts[1])


def _command_blocks[
    S: AppState
](mut tree: CommandTree[S], id: CommandId, top: Bool) raises -> String:
    var np = tree.node(id)
    var out = String()
    if top:
        out += ".TP\n"
    out += "\\fB" + tree.name(id) + "\\fP"
    var tail = _tail(np[].cmd.use)
    if tail != "":
        out += " " + tail
    out += "\n.RS 4\n" + _esc(np[].cmd.short) + "\n.RE\n"
    if _has_flags(tree, id):
        out += ".TP\n\\fBOPTIONS\\fP\n.RS 4\n" + _flags_block(tree, id, False) + ".RE\n"
    var kids = _visible_children(tree, id)
    if len(kids) > 0:
        out += ".TP\n\\fBCOMMANDS\\fP\n.RS 4\n"
        for i in range(len(kids)):
            out += _command_blocks(tree, kids[i], i > 0)
        out += ".RE\n"
    return out^


def render_man[
    S: AppState
](mut tree: CommandTree[S], date: String = "1970-01-01") raises -> String:
    """The page for the whole tree rooted at the tree's root."""
    var root = tree.root()
    var np = tree.node(root)
    var name = tree.name(root)
    var out = (
        ".TH "
        + name.upper()
        + ' 1 "'
        + date
        + '" "'
        + name
        + '" "'
        + np[].cmd.short
        + '"\n'
    )
    out += ".SH NAME\n" + name + " - " + _esc(np[].cmd.short) + "\n"
    out += ".SH SYNOPSIS\n\\fB" + name + "\\fP [\\fIoptions\\&.\\&.\\&.\\fP]"
    out += " [\\fIargument\\&.\\&.\\&.\\fP]\n"
    out += ".SH DESCRIPTION\n"
    if np[].cmd.long != "":
        var lines = np[].cmd.long.split("\n")
        var prev_blank = False
        for raw in lines:
            var l = String(raw)
            if l == "":
                if not prev_blank:
                    out += ".PP\n.PP\n"
                prev_blank = True
                continue
            prev_blank = False
            out += _esc(l) + "\n"
    if _has_flags(tree, root):
        out += ".SH OPTIONS\n" + _flags_block(tree, root, True)
    var kids = _visible_children(tree, root)
    if len(kids) > 0:
        out += ".SH COMMANDS\n"
        for k in kids:
            out += _command_blocks(tree, k, True)
    return out^
