"""tui.glow.source: markdown source resolution (glow main.go/utils).

Pure helpers from upstream glow: frontmatter stripping, markdown-file
classification, code wrapping, `github://`/`gitlab://` shorthand and
README API URLs, and path expansion. Fetching (HTTP) lives in the CLI,
which shells out to `curl` when present.
"""

from tui.tea.ffi import getenv


def is_markdown_file(path: String) -> Bool:
    """GLOW-001: `utils.IsMarkdownFile` — no extension means markdown;
    .md/.mdown/.mkdn/.mkd/.markdown (case-insensitive) are markdown,
    anything else with an extension is code."""
    var dot = path.rfind(".").or_else(-1)
    if dot < 0:
        return True
    var slash = path.rfind("/").or_else(-1)
    if dot < slash:
        return True
    var ext = path[byte=dot:].lower()
    return (
        ext == ".md"
        or ext == ".mdown"
        or ext == ".mkdn"
        or ext == ".mkd"
        or ext == ".markdown"
    )


def file_extension(path: String) -> String:
    """Extension without the dot (for code-block language names)."""
    var dot = path.rfind(".").or_else(-1)
    var slash = path.rfind("/").or_else(-1)
    if dot < 0 or dot < slash or dot == path.byte_length() - 1:
        return String()
    return String(path[byte = dot + 1 :])


def wrap_code_block(text: String, language: String) -> String:
    """GLOW-002: `utils.WrapCodeBlock`."""
    return "```" + language + "\n" + text + "```"


def remove_frontmatter(content: String) -> String:
    """GLOW-003: `utils.RemoveFrontmatter` — a leading `---` line (plus
    an optional blank line) up to the next `---` line is dropped."""
    var lines = content.split("\n")
    if len(lines) == 0:
        return content.copy()
    var first = String(lines[0]).strip()
    if first != "---":
        return content.copy()
    var i = 1
    # yamlPattern permits one blank line right after the opening ---
    if i < len(lines) and String(lines[i]).strip() == "":
        i += 1
    while i < len(lines):
        if String(lines[i]).strip() == "---":
            var rest = List[String]()
            for k in range(i + 1, len(lines)):
                rest.append(String(lines[k]))
            return "\n".join(rest)
        i += 1
    return content.copy()


def expand_path(path: String) -> String:
    """GLOW-004: `utils.ExpandPath` — leading `~` and `$VAR`s expand."""
    var out = path.copy()
    if out.startswith("~/"):
        var home = getenv("HOME")
        if home:
            out = String(home.value()) + String(out[byte=1:])
    elif out == "~":
        var home = getenv("HOME")
        if home:
            out = home.value()
    var res = String()
    var i = 0
    var bs = out.as_bytes()
    while i < len(bs):
        var b = bs[i]
        if b == 36 and i + 1 < len(bs) and bs[i + 1] == 123:  # ${VAR}
            var j = i + 2
            var name = String()
            while j < len(bs) and bs[j] != 125:
                name += chr(Int(bs[j]))
                j += 1
            var v = getenv(name)
            if v:
                res += v.value()
            i = j + 1
            continue
        if b == 36:  # $VAR
            var j = i + 1
            var name = String()
            while j < len(bs):
                var c = bs[j]
                var ok = (
                    (c >= 65 and c <= 90)
                    or (c >= 97 and c <= 122)
                    or (c >= 48 and c <= 57)
                    or c == 95
                )
                if not ok:
                    break
                name += chr(Int(c))
                j += 1
            if name.byte_length() > 0:
                var v = getenv(name)
                if v:
                    res += v.value()
                i = j
                continue
        res += chr(Int(b))
        i += 1
    return res^


def _host_and_path(url: String, proto: String) -> Tuple[String, String]:
    """(host, repo-path) for github:// / gitlab:// shorthands."""
    var rest = String(url[byte = proto.byte_length() :])
    var parts = rest.split("/")
    if len(parts) != 2:
        return (String(), String())
    _ = parts
    var host = "github.com" if proto == "github://" else "gitlab.com"
    return (host, rest)


def readme_repo(arg: String) -> Tuple[String, String]:
    """GLOW-005: parse a GitHub/GitLab README reference.

    Accepts `github://owner/repo`, `gitlab://owner/repo`, and
    `https://github.com/owner/repo...` paths. Returns (host, "owner/repo")
    or ("", "") when `arg` is not a forge README reference."""
    if arg.startswith("github://"):
        return _host_and_path(arg, "github://")
    if arg.startswith("gitlab://"):
        return _host_and_path(arg, "gitlab://")
    var marker = "github.com/"
    var host = "github.com"
    var idx = arg.find(marker)
    if not idx:
        marker = "gitlab.com/"
        host = "gitlab.com"
        idx = arg.find(marker)
    if not idx:
        return (String(), String())
    var rest = String(arg[byte = idx.value() + marker.byte_length() :])
    var parts = rest.split("/")
    if len(parts) < 2 or String(parts[0]).byte_length() == 0:
        return (String(), String())
    var repo = String(parts[1])
    # Strip a trailing .git or query/fragment off the repo segment.
    var cut = repo.byte_length()
    for sep in [".git", "?", "#"]:
        var at = repo.find(sep)
        if at and at.value() < cut:
            cut = at.value()
    var trimmed = String(repo[byte=0:cut])
    repo = trimmed^
    if repo.byte_length() == 0:
        return (String(), String())
    return (host, String(parts[0]) + "/" + repo)


def readme_api_url(host: String, owner_repo: String) -> String:
    """GLOW-006: the forge README API URL (`findGitHubREADME`)."""
    return "https://api." + host + "/repos/" + owner_repo + "/readme"


def parse_download_url(json_text: String) -> String:
    """GLOW-007: extract `download_url` from a forge README API reply."""
    var key = '"download_url"'
    var at = json_text.find(key)
    if not at:
        return String()
    var rest = String(json_text[byte = at.value() + key.byte_length() :])
    var colon = rest.find(":")
    if not colon:
        return String()
    var after_colon = String(rest[byte = colon.value() + 1 :].strip())
    rest = after_colon^
    if not rest.startswith('"'):
        return String()
    var out = String()
    var bs = rest.as_bytes()
    var i = 1
    while i < len(bs):
        var b = bs[i]
        if b == 92 and i + 1 < len(bs):  # escape: \/, \\, \", \n ...
            var e = bs[i + 1]
            if e == 110:
                out += "\n"
            elif e == 116:
                out += "\t"
            elif e == 114:
                out += "\r"
            else:
                out += chr(Int(e))
            i += 2
            continue
        if b == 34:
            break
        out += chr(Int(b))
        i += 1
    return out^


def is_url(arg: String) -> Bool:
    """GLOW-008: `isURL` — an absolute URI containing `://`."""
    if "://" not in arg:
        return False
    var scheme = String(arg[byte = 0 : arg.find("://").value()])
    if scheme.byte_length() == 0:
        return False
    for b in scheme.as_bytes():
        var ok = (
            (b >= 65 and b <= 90)
            or (b >= 97 and b <= 122)
            or (b >= 48 and b <= 57)
            or b == 43
            or b == 45
            or b == 46
        )
        if not ok:
            return False
    var first = scheme.as_bytes()[0]
    return (first >= 65 and first <= 90) or (first >= 97 and first <= 122)
