"""tui.cobra.scripts: completion script generators (COB-340..COB-348).

Bash v2, zsh, fish and powershell. The script bodies are cobra's, adapted
verbatim (templates derived from the goldens, see
scripts/gen_cobra_scripts.py); this module substitutes the program name
forms. Bash v1 (tree-driven) is not implemented yet.
"""

from tui.cobra.script_templates import (
    bash_v1_template,
    bash_v2_template,
    fish_template,
    powershell_template,
    zsh_template,
)


def _cp_int(cp: StringSlice[...]) -> Int:
    """First codepoint of `cp` as an Int (non-raising `ord`)."""
    for c in String(cp).codepoints():
        return Int(c)
    return 0


def _ident(name: String) -> String:
    return name.replace("-", "_").replace(":", "_")


def _upper_ident(name: String) -> String:
    var out = String()
    for cp in name.upper().codepoint_slices():
        var c = _cp_int(cp)
        if (c >= 65 and c <= 90) or (c >= 48 and c <= 57) or c == 95:
            out += cp
        else:
            out += "_"
    return out


def _ljust(s: String, width: Int) -> String:
    var n = s.count_codepoints()
    if n >= width:
        return s
    return s + String(" ") * (width - n)


def _render(tpl: String, name: String, compcmd: String) -> String:
    var out = tpl.replace("\x01H", _ljust(name, 36))
    out = out.replace("\x01R", name)
    out = out.replace("\x01I", _ident(name))
    out = out.replace("\x01U", _upper_ident(name))
    out = out.replace("\x01F", name.replace(":", "__"))
    return out.replace("\x01C", compcmd)


def _compcmd(include_desc: Bool) -> String:
    return "__complete" if include_desc else "__completeNoDesc"


def gen_bash_completion_v2(name: String, include_desc: Bool) -> String:
    """COB-340/341."""
    return _render(bash_v2_template(), name, _compcmd(include_desc))


def gen_zsh_completion(name: String, include_desc: Bool) -> String:
    """COB-345."""
    return _render(zsh_template(), name, _compcmd(include_desc))


def gen_fish_completion(name: String, include_desc: Bool) -> String:
    """COB-347."""
    return _render(fish_template(), name, _compcmd(include_desc))


def gen_powershell_completion(name: String, include_desc: Bool) -> String:
    """COB-348."""
    return _render(powershell_template(), name, _compcmd(include_desc))


def gen_bash_completion(name: String) -> String:
    """COB-342 for a root command without flags, subcommands or custom
    completions (the `prog` goldens). Tree-driven functions are not ported."""
    return _render(bash_v1_template(), name, "__completeNoDesc")


def mark_zsh_comp_positional_argument_file(
    argument_position: Int, pattern: String = ""
) -> String:
    """COB-346: deprecated upstream no-op; returns success (empty error)."""
    _ = argument_position
    _ = pattern
    return String()


def mark_zsh_comp_positional_argument_words(
    argument_position: Int, words: List[String]
) raises -> String:
    """COB-346: deprecated no-op; upstream panics only for position < 1,
    which the no-op never checks (matching the Go stub)."""
    _ = argument_position
    _ = words
    return String()
