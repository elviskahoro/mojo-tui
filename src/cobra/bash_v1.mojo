"""tui.cobra.bash_v1: the legacy bash completion script generated from a
command tree (COB-342..344). The fixed preamble/postamble come from the
goldens (script_templates); the per-command functions are written here.
"""

from tui.cobra import AppState, CommandId, CommandTree
from tui.cobra.script_templates import bash_v1_post, bash_v1_pre
from tui.cobra.scripts import _render
from tui.pflag.flagset import FlagRef

comptime CUSTOM_ANNOTATION = "cobra_annotation_bash_completion_custom"
comptime EXT_ANNOTATION = "cobra_annotation_bash_completion_filename_extensions"
comptime DIR_ANNOTATION = "cobra_annotation_bash_completion_subdirs_in_dir"


def _sorted(mut v: List[String]):
    for i in range(1, len(v)):
        var x = v[i]
        var j = i - 1
        while j >= 0 and v[j] > x:
            v[j + 1] = v[j]
            j -= 1
        v[j + 1] = x


def _fn_path[S: AppState](mut tree: CommandTree[S], id: CommandId) raises -> String:
    """`root_echo_times`: the command path with `:` as `__`."""
    return tree.command_path(id).replace(" ", "_").replace(":", "__")


def _flag_lines[
    S: AppState
](mut tree: CommandTree[S], id: CommandId, root_name: String) raises -> String:
    var out = String()
    var inherited = tree.inherited_flags(id)
    var all = List[FlagRef]()
    # Non-inherited flags first, then the inherited ones, each sorted.
    for fr in tree.flags(id)[].flags():
        if inherited[].lookup(fr[].name) == None:
            all.append(fr)
    for fr in tree.flags(id)[].flags():
        if inherited[].lookup(fr[].name) != None:
            all.append(fr)
    var own_persistent = tree.persistent_flags(id)
    for fr in all:
        if fr[].hidden or fr[].deprecated != "":
            continue
        var is_bool = fr[].no_opt_def_val != ""
        var name = fr[].name
        var short = fr[].shorthand
        # Completion handler: custom function, extensions, directories, then
        # a registered completion source (COB-343).
        var handler = String()
        if CUSTOM_ANNOTATION in fr[].annotations:
            handler = fr[].annotations[CUSTOM_ANNOTATION][0]
        elif EXT_ANNOTATION in fr[].annotations:
            var exts = fr[].annotations[EXT_ANNOTATION].copy()
            if len(exts) > 0:
                handler = (
                    "__"
                    + root_name
                    + "_handle_filename_extension_flag "
                    + String("|").join(exts)
                )
            else:
                handler = "_filedir"  # MarkFlagFilename without extensions
        elif DIR_ANNOTATION in fr[].annotations:
            handler = "_filedir -d"
        elif tree._flag_completion_tag(id, name) != "":
            handler = "__" + root_name + "_handle_go_custom_completion"
        # The long form, its handler, then the shorthand and its handler.
        if is_bool:
            out += '    flags+=("--' + name + '")\n'
        else:
            out += '    flags+=("--' + name + '=")\n'
            out += '    two_word_flags+=("--' + name + '")\n'
        if handler != "":
            out += '    flags_with_completion+=("--' + name + '")\n'
            out += '    flags_completion+=("' + handler + '")\n'
        if short != "":
            if is_bool:
                out += '    flags+=("-' + short + '")\n'
            else:
                out += '    two_word_flags+=("-' + short + '")\n'
            if handler != "":
                out += '    flags_with_completion+=("-' + short + '")\n'
                out += '    flags_completion+=("' + handler + '")\n'
        # COB-344: with traverse_children the local flags are not listed.
        if (
            own_persistent[].lookup(name) == None
            and inherited[].lookup(name) == None
            and not tree.node(tree.root_of(id))[].cmd.traverse_children
        ):
            out += '    local_nonpersistent_flags+=("--' + name + '")\n'
            if not is_bool:
                out += '    local_nonpersistent_flags+=("--' + name + '=")\n'
            if short != "":
                out += '    local_nonpersistent_flags+=("-' + short + '")\n'
    return out^


def _command_function[
    S: AppState
](
    mut tree: CommandTree[S], id: CommandId, root_name: String, is_root: Bool
) raises -> String:
    var np = tree.node(id)
    var fname = (
        "_" + root_name + "_root_command" if is_root else "_" + _fn_path(tree, id)
    )
    var out = fname + "()\n{\n"
    out += '    last_command="' + _fn_path(tree, id) + '"\n\n'
    out += "    command_aliases=()\n\n    commands=()\n"
    for cid in tree.commands(id):
        if not (tree.is_available_command(cid) or tree.node(id)[].help_command == cid):
            continue
        var cname = tree.name(cid)
        out += '    commands+=("' + cname + '")\n'
        var aliases = tree.node(cid)[].cmd.aliases.copy()
        if len(aliases) > 0:
            _sorted(aliases)
            out += (
                '    if [[ -z "${BASH_VERSION:-}" || "${BASH_VERSINFO[0]:-}" -gt 3 ]];'
                " then\n"
            )
            for a in aliases:
                out += '        command_aliases+=("' + a + '")\n'
                out += '        aliashash["' + a + '"]="' + cname + '"\n'
            out += "    fi\n"
    out += "\n    flags=()\n    two_word_flags=()\n    local_nonpersistent_flags=()\n"
    out += "    flags_with_completion=()\n    flags_completion=()\n\n"
    if np[].cmd.disable_flag_parsing:
        out += "    flag_parsing_disabled=1\n"
    out += _flag_lines(tree, id, root_name)
    out += "\n    must_have_one_flag=()\n"
    var inherited = tree.inherited_flags(id)
    for fr in tree.flags(id)[].flags():
        if fr[].hidden or fr[].deprecated != "":
            continue
        if "cobra_annotation_bash_completion_one_required_flag" in fr[].annotations:
            var is_bool = fr[].no_opt_def_val != ""
            out += (
                '    must_have_one_flag+=("--'
                + fr[].name
                + ("" if is_bool else "=")
                + '")\n'
            )
    out += "    must_have_one_noun=()\n"
    var nouns = List[String]()
    for v in np[].cmd.valid_args:
        nouns.append(String(v.split("\t")[0]))
    _sorted(nouns)
    for n in nouns:
        out += '    must_have_one_noun+=("' + n + '")\n'
    if np[].cmd.valid_args_function != "":
        out += "    has_completion_function=1\n"
    out += "    noun_aliases=()\n"
    var na = np[].cmd.arg_aliases.copy()
    _sorted(na)
    for a in na:
        out += '    noun_aliases+=("' + a + '")\n'
    out += "}\n\n"
    return out^


def _emit[
    S: AppState
](
    mut tree: CommandTree[S], id: CommandId, root_name: String, is_root: Bool
) raises -> String:
    """Deepest first: children's functions precede their parent's."""
    var out = String()
    for cid in tree.commands(id):
        if tree.is_available_command(cid) or tree.node(id)[].help_command == cid:
            out += _emit(tree, cid, root_name, False)
    out += _command_function(tree, id, root_name, is_root)
    return out^


def gen_bash_completion_tree[S: AppState](mut tree: CommandTree[S]) raises -> String:
    """`GenBashCompletion` for the whole tree (COB-342)."""
    var root = tree.root()
    var name = tree.name(root)
    var out = _render(bash_v1_pre(), name, "__completeNoDesc")
    var custom = tree.node(root)[].cmd.bash_completion_function
    if custom != "":
        out += custom + "\n"
    out += _emit(tree, root, name, True)
    out += _render(bash_v1_post(), name, "__completeNoDesc")
    return out^
