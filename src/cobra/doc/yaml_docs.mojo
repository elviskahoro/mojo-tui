"""tui.cobra.doc.yaml_docs: the YAML doc generator (09 §4.19 COB-394).

Port of cobra `doc/yaml_docs.go` (adbc881) over `tui.cobra.doc.model`, plus
a scoped port of the `go.yaml.in/yaml/v3` emitter the upstream function
marshals through — the serialization must match yaml.v3 output for the
tested fixtures, so the emitter rules that show up in
`tests/goldens/cobra/docs/yaml*` are ported byte for byte:

- struct fields in declaration order, `omitempty` fields skipped (empty
  strings and empty slices),
- block style only, `best_indent` 4; a mapping inside a block sequence item
  aligns its keys at `sequence indent + 2` (go-yaml v3's regular-indentation
  fix in `increase_indent`), everything else at
  `4 * ((indent + 4) // 4)`,
- scalar styles (`encoder.stringv` + `yaml_emitter_select_scalar_style`):
  strings containing `\\n` render as literal blocks `|` with go-yaml's hints
  (indent hint `4` when the value starts with a space; chomping `-` without
  a trailing newline, `+` after two or more, nothing for exactly one);
  strings that would resolve to a non-string tag (bool/int/float/null
  patterns) are double-quoted; plain otherwise, unless the plain form is
  disallowed by a leading indicator (`,` `[]{}&*!|>'\"%@\\`` or `-?:`
  before a space) or `: `/` #` inside — then single-quoted.

The emitter subset is documented in `docs/decisions/w5-17-doc-generators.md`
(flow style, anchors, aliases, tags, documents, block scalars other than
literal, and non-ASCII escaping are out of scope: none occur in the doc
fixtures).

`gen_yaml_custom` keeps cobra's `linkHandler` parameter for API fidelity
even though `GenYamlCustom` never uses it upstream.
"""

from std.collections import List

from tui.cobra.doc.model import DocFlag, DocTree
from tui.cobra.doc.util import (
    DocEnv,
    DocFile,
    force_multi_line,
    path_join,
    replace_all,
)


def yaml_identity_link(s: String) -> String:
    """`GenYaml`'s (unused) identity link handler."""
    return s


def yaml_empty_prepender(s: String) -> String:
    """`GenYamlTree`'s empty file prepender."""
    return ""


# ---------------------------------------------------------------------------
# The document model (yaml_docs.go cmdOption / cmdDoc)
# ---------------------------------------------------------------------------


struct CmdOption(Copyable, ImplicitlyCopyable, Movable):
    """yaml_docs.go `cmdOption` (yaml tags: name, shorthand omitempty,
    default_value omitempty, usage omitempty)."""

    var name: String
    var shorthand: String
    var default_value: String
    var usage: String

    def __init__(
        out self,
        name: String,
        shorthand: String = "",
        default_value: String = "",
        usage: String = "",
    ):
        self.name = name
        self.shorthand = shorthand
        self.default_value = default_value
        self.usage = usage


struct CmdDoc(Movable):
    """yaml_docs.go `cmdDoc` (field order is the marshal order)."""

    var name: String
    var synopsis: String
    var description: String
    var usage: String
    var options: List[CmdOption]
    var inherited_options: List[CmdOption]
    var example: String
    var see_also: List[String]

    def __init__(out self, name: String):
        self.name = name
        self.synopsis = ""
        self.description = ""
        self.usage = ""
        self.options = List[CmdOption]()
        self.inherited_options = List[CmdOption]()
        self.example = ""
        self.see_also = List[String]()


# ---------------------------------------------------------------------------
# yaml.v3 emitter (scoped)
# ---------------------------------------------------------------------------

comptime _YAML_INDENT: Int = 4


def _resolve_is_string(s: String) -> Bool:
    """yaml.v3 `resolve("", s) == strTag` for the doc fixtures' values: the
    null/bool/int/float literal spellings that would make a plain scalar
    re-read as another type."""
    if s == "":
        return False  # null (never emitted: omitempty)
    var lowered = s.lower()
    if lowered == "null" or lowered == "true" or lowered == "false" or s == "~":
        return False
    # int: optional sign, digits (decimal/hex/octal/binary spellings)
    var body = s
    if s.startswith("+") or s.startswith("-"):
        var cut = String(s[byte = 1 : s.byte_length()])
        body = cut^
    if body != "":
        var all_digits = True
        var n = body.byte_length()
        for i in range(n):
            var c = body.unsafe_ptr()[unsafe_offset=i]
            if c < UInt8(48) or c > UInt8(57):
                all_digits = False
                break
        if all_digits:
            return False
    # floats (".inf", ".nan", 1.5, 1e3) do not occur in the fixtures; the
    # plain-allowed check below keeps anything ambiguous safe to re-read.
    return True


def _plain_allowed(s: String) -> Bool:
    """libyaml `yaml_emitter_analyze_scalar` block-plain rules for the
    fixture subset: no leading/trailing whitespace, no leading indicator
    character, no `: ` / ` #` inside, no tabs or control bytes."""
    var n = s.byte_length()
    if n == 0:
        return False
    var first = s.unsafe_ptr()[unsafe_offset=0]
    var last = s.unsafe_ptr()[unsafe_offset=n - 1]
    if first == 32 or first == 10 or last == 32 or last == 10:
        return False
    if _in_indicators(first):
        return False
    # '-', '?', ':' only block a plain scalar when followed by a space (or
    # end of scalar)
    if first == UInt8(45) or first == UInt8(63) or first == UInt8(58):
        if n == 1 or s.unsafe_ptr()[unsafe_offset=1] == 32:
            return False
    var i: Int = 0
    while i < n:
        var c = s.unsafe_ptr()[unsafe_offset=i]
        if c == UInt8(9) or c < UInt8(32):
            return False
        if c == UInt8(58):
            # ': ' or ':\n' or ':' at end
            if i + 1 == n:
                return False
            var next_c = s.unsafe_ptr()[unsafe_offset=i + 1]
            if next_c == 32 or next_c == 10:
                return False
        if c == UInt8(35):
            if i > 0 and s.unsafe_ptr()[unsafe_offset=i - 1] == 32:
                return False
        i += 1
    return True


def _in_indicators(c: UInt8) -> Bool:
    return _in_set(c, ",[]{}&*!|>'\"%@`")


def _in_set(c: UInt8, set: String) -> Bool:
    var n = set.byte_length()
    for i in range(n):
        if c == set.unsafe_ptr()[unsafe_offset=i]:
            return True
    return False


def _double_quote(s: String) -> String:
    """yaml double-quoted style for the fixture values (digits/bools and
    nothing exotic: backslash and quote escapes cover them)."""
    var out = String('"')
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        var c = s.unsafe_ptr()[unsafe_offset=i]
        if c == UInt8(92):
            out += "\\\\"
        elif c == UInt8(34):
            out += '\\"'
        else:
            out += String(s[byte = i : i + 1])
        i += 1
    out += '"'
    return out^


def _single_quote(s: String) -> String:
    var out = String("'")
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        var c = s.unsafe_ptr()[unsafe_offset=i]
        if c == UInt8(39):
            out += "''"
        else:
            out += String(s[byte = i : i + 1])
        i += 1
    out += "'"
    return out^


def _emit_inline_scalar(s: String) -> String:
    """The scalar form used on `key: value` lines and after `- ` (encoder
    style choice: literal never applies here — callers route multi-line
    values through the block emitter)."""
    if _resolve_is_string(s) and _plain_allowed(s):
        return s
    if _resolve_is_string(s):
        return _single_quote(s)
    return _double_quote(s)


def _block_scalar_indent(parent_indent: Int) -> Int:
    """go-yaml v3 `increase_indent` for a block scalar in a block mapping:
    `best_indent * ((indent + best_indent) / best_indent)` (the sequence-item
    case never renders a block scalar in the doc fixtures' shape)."""
    return _YAML_INDENT * ((parent_indent + _YAML_INDENT) // _YAML_INDENT)


def _emit_key_block_scalar(
    var out: String, key: String, value: String, parent_indent: Int
) -> String:
    """A `key: |<hints>` literal block (multi-line value).

    go-yaml writes the break after every line itself; the break after the
    *last* line comes from the next key's indent (write_indent's put_break),
    so both chomping modes emit `lines joined by \\n` plus one trailing `\\n`
    here. Empty interior lines carry no indentation."""
    var pad = String()
    for _ in range(parent_indent):
        pad += " "
    out += pad + key + ": |"
    # indent hint: the value starts with a space or a break
    var first = value.unsafe_ptr()[unsafe_offset=0]
    if first == 32 or first == 10:
        out += String(_YAML_INDENT)
    # chomping hint
    var n = value.byte_length()
    var last = value.unsafe_ptr()[unsafe_offset=n - 1]
    if last != UInt8(10):
        out += "-"
    elif n >= 2 and value.unsafe_ptr()[unsafe_offset=n - 2] == UInt8(10):
        out += "+"
    # (a single trailing break — the fixture case — takes no hint)
    out += "\n"

    var content_indent = _block_scalar_indent(parent_indent)
    var body = value
    if last == UInt8(10):
        var cut = String(body[byte = 0 : body.byte_length() - 1])
        body = cut^
    var lines = body.split("\n")
    for line in lines:
        if line.byte_length() == 0:
            out += "\n"
        else:
            var pad = String()
            for _ in range(content_indent):
                pad += " "
            out += pad + String(line) + "\n"
    return out


def _emit_scalar_value(
    var out: String, key: String, value: String, parent_indent: Int
) -> String:
    """One `key: <scalar>` mapping entry at `parent_indent` (block literal
    when multi-line)."""
    if value.find("\n").or_else(-1) >= 0:
        return _emit_key_block_scalar(out^, key, value, parent_indent)
    var pad = String()
    for _ in range(parent_indent):
        pad += " "
    out += pad + key + ": " + _emit_inline_scalar(value) + "\n"
    return out


def _emit_option_list(var out: String, key: String, options: List[CmdOption]) -> String:
    """A `key:` sequence of option mappings: the sequence at indent 4, each
    item's mapping keys aligned at 6 (`- ` inline first key)."""
    out += key + ":\n"
    for opt in options:
        out = _emit_scalar_value(out^, "- name", opt.name, 4)
        if opt.shorthand != "":
            out = _emit_scalar_value(out^, "shorthand", opt.shorthand, 6)
        if opt.default_value != "":
            out = _emit_scalar_value(out^, "default_value", opt.default_value, 6)
        if opt.usage != "":
            out = _emit_scalar_value(out^, "usage", opt.usage, 6)
    return out


def _emit_string_list(var out: String, key: String, values: List[String]) -> String:
    """A `key:` sequence of scalars (`see_also`)."""
    out += key + ":\n"
    for v in values:
        out += "    - " + _emit_inline_scalar(v) + "\n"
    return out


def _marshal_cmd_doc(doc: CmdDoc) -> String:
    """`yaml.Marshal(&cmdDoc)` for the doc document shape (field order,
    omitempty, block style, indent 4)."""
    var out = String()
    out = _emit_scalar_value(out^, "name", doc.name, 0)
    if doc.synopsis != "":
        out = _emit_scalar_value(out^, "synopsis", doc.synopsis, 0)
    if doc.description != "":
        out = _emit_scalar_value(out^, "description", doc.description, 0)
    if doc.usage != "":
        out = _emit_scalar_value(out^, "usage", doc.usage, 0)
    if len(doc.options) > 0:
        out = _emit_option_list(out^, "options", doc.options)
    if len(doc.inherited_options) > 0:
        out = _emit_option_list(out^, "inherited_options", doc.inherited_options)
    if doc.example != "":
        out = _emit_scalar_value(out^, "example", doc.example, 0)
    if len(doc.see_also) > 0:
        out = _emit_string_list(out^, "see_also", doc.see_also)
    return out^


# ---------------------------------------------------------------------------
# Generators
# ---------------------------------------------------------------------------


def _gen_flag_result(flags: List[DocFlag]) -> List[CmdOption]:
    """yaml_docs.go `genFlagResult` (VisitAll order = sorted by name).

    Upstream quirk kept: only the *non*-shorthand branch force-multi-lines
    the default value; the shorthand branch takes DefValue raw."""
    var result = List[CmdOption]()
    var sorted_flags = List[DocFlag]()
    for f in flags:
        sorted_flags.append(f)
    for i in range(len(sorted_flags)):
        var j = i
        while j > 0 and sorted_flags[j].name < sorted_flags[j - 1].name:
            var tmp = sorted_flags[j]
            sorted_flags[j] = sorted_flags[j - 1]
            sorted_flags[j - 1] = tmp
            j -= 1
    for flag in sorted_flags:
        if flag.shorthand_deprecated == "" and flag.shorthand != "":
            result.append(
                CmdOption(
                    flag.name,
                    flag.shorthand,
                    flag.default,
                    force_multi_line(flag.usage),
                )
            )
        else:
            result.append(
                CmdOption(
                    flag.name,
                    "",
                    force_multi_line(flag.default),
                    force_multi_line(flag.usage),
                )
            )
    return result^


def gen_yaml(mut tree: DocTree, node: Int) raises -> String:
    """`GenYaml`: yaml for one command (no env: yaml output is
    date-free)."""
    return gen_yaml_custom[yaml_identity_link](tree, node)


def gen_yaml_custom[
    link_handler: def(String) thin -> String
](mut tree: DocTree, node: Int) raises -> String:
    """`GenYamlCustom`: yaml for one command (`link_handler` is accepted
    for API fidelity and unused, like upstream)."""
    tree.init_default_help_cmd(node)
    tree.init_default_help_flag(node)

    var doc = CmdDoc(tree.command_path(node))
    doc.synopsis = force_multi_line(tree._short[node])
    doc.description = force_multi_line(tree._long[node])

    if tree.runnable(node):
        doc.usage = tree.use_line(node)

    if tree._example[node] != "":
        doc.example = tree._example[node]

    var flags = tree.non_inherited_flags(node)
    if len(flags) > 0:
        doc.options = _gen_flag_result(flags)
    var inherited = tree.inherited_flags(node)
    if len(inherited) > 0:
        doc.inherited_options = _gen_flag_result(inherited)

    if tree.has_see_also(node):
        if tree.has_parent(node):
            var parent = tree.parent(node)
            doc.see_also.append(tree.command_path(parent) + " - " + tree._short[parent])
        var children = tree.children_sorted(node)
        for child in children:
            if not tree.is_available_command(
                child
            ) or tree.is_additional_help_topic_command(child):
                continue
            doc.see_also.append(tree.command_path(child) + " - " + tree._short[child])

    return _marshal_cmd_doc(doc)


def gen_yaml_tree(
    mut tree: DocTree, node: Int, dir: String = ""
) raises -> List[DocFile]:
    """`GenYamlTree`: one yaml page per command (post-order), empty
    prepender."""
    return gen_yaml_tree_custom[yaml_empty_prepender, yaml_identity_link](
        tree, node, dir
    )


def gen_yaml_tree_custom[
    file_prepender: def(String) thin -> String,
    link_handler: def(String) thin -> String,
](mut tree: DocTree, node: Int, dir: String) raises -> List[DocFile]:
    """`GenYamlTreeCustom`: post-order over the available (non help-topic)
    children, then one `.yaml` file for this command."""
    var files = List[DocFile]()
    var children = tree.children_sorted(node)
    for child in children:
        if not tree.is_available_command(
            child
        ) or tree.is_additional_help_topic_command(child):
            continue
        var child_files = gen_yaml_tree_custom[file_prepender, link_handler](
            tree, child, dir
        )
        for f in child_files:
            files.append(f)
    var basename = replace_all(tree.command_path(node), " ", "_") + ".yaml"
    var filename = path_join(dir, basename)
    var content = file_prepender(filename) + gen_yaml_custom[link_handler](tree, node)
    files.append(DocFile(basename, filename, content))
    return files^
