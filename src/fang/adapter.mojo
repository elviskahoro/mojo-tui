"""tui.fang.adapter: build a fang `HelpModel` from a cobra command (CLI-142,
144, 146, 156..160, 170)."""

from tui.cobra import AppState, CommandId, CommandTree
from tui.cobra.support import FLAG_SET_BY_COBRA_ANNOTATION
from tui.fang.help import CmdRow, FlagRow, HelpModel, usage_line


def _use_tail(use: String) -> String:
    """The use string without its first word (the name)."""
    var parts = use.split(" ", 1)
    if len(parts) < 2:
        return String()
    return String(parts[1])


def help_model[
    S: AppState
](mut tree: CommandTree[S], id: CommandId) raises -> HelpModel:
    """The help page data for `id`. Call after the default help/version
    flags and the help/completion commands exist (fang's execute adds them)."""
    var np = tree.node(id)
    var use = tree.command_path(id)
    var tail = _use_tail(np[].cmd.use)
    if tail != "":
        use += " " + tail
    var m = HelpModel(use)
    m.description = np[].cmd.long if np[].cmd.long != "" else np[].cmd.short
    m.has_available_subs = tree.has_available_sub_commands(id)
    m.examples = np[].cmd.example
    for g in tree.groups(id):
        m.group_ids.append(g.id)
        m.group_titles.append(g.title)
    for cid in tree.commands(id):
        var cp = tree.node(cid)
        if cp[].cmd.hidden:
            continue
        # CLI-156: `[--flags]` shows for commands that define local flags.
        var has_local = False
        tree.merge_persistent_flags(cid)
        var inherited = tree.inherited_flags(cid)
        for lf in tree.flags(cid)[].flags():
            if FLAG_SET_BY_COBRA_ANNOTATION in lf[].annotations:
                continue
            if inherited[].lookup(lf[].name) == None:
                has_local = True
        var key = usage_line(
            cp[].cmd.use, tree.has_available_sub_commands(cid), has_local
        )
        m.commands.append(CmdRow(cp[].cmd.group_id, key, cp[].cmd.short))
    tree.merge_persistent_flags(id)
    var rows = List[FlagRow]()
    for fr in tree.flags(id)[].flags():
        if fr[].hidden:
            continue
        rows.append(FlagRow(fr[].name, fr[].shorthand, fr[].usage, fr[].def_value))
    m.flags = rows^
    m.has_flags = len(m.flags) > 0
    # CLI-154: names for example highlighting.
    var root = tree.root()
    m.root_names.append(tree.name(root))
    for a in tree.node(root)[].cmd.aliases:
        m.root_names.append(a)
    for i in range(len(tree.nodes)):
        var cid = CommandId(i)
        if cid == root:
            continue
        var full = tree.command_path(cid)
        var parts = full.split(" ", 1)
        if len(parts) < 2:
            continue
        var rel = String(parts[1])
        m.command_paths.append(rel)
        for a in tree.node(cid)[].cmd.aliases:
            var segs = rel.split(" ")
            var prefix = String()
            for k in range(len(segs) - 1):
                prefix += String(segs[k]) + " "
            m.command_paths.append(prefix + a)
    return m^
