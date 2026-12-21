"""GLOW-001..008, 011..015: glow source helpers, listing, pager search."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.glamour import RenderOptions, render_markdown, strip_ansi
from tui.glow import (
    DocEntry,
    collect_markdown,
    entry_title,
    expand_path,
    file_extension,
    filter_entries,
    find_next_line,
    is_markdown_file,
    is_url,
    parse_download_url,
    readme_api_url,
    readme_repo,
    remove_frontmatter,
    wrap_code_block,
)


def _lines_of(s: String) -> List[String]:
    var out = List[String]()
    for ln in s.split("\n"):
        out.append(String(ln))
    return out^


def test_is_markdown_file() raises:
    """GLOW-001."""
    assert_true(is_markdown_file("README.md"))
    assert_true(is_markdown_file("notes.MARKDOWN"))
    assert_true(is_markdown_file("noextension"))
    assert_true(is_markdown_file("dir.with.dots/file"))
    assert_false(is_markdown_file("main.go"))
    assert_false(is_markdown_file("script.py"))


def test_wrap_code_block() raises:
    """GLOW-002."""
    assert_equal(wrap_code_block("x := 1\n", "go"), "```go\nx := 1\n```")
    assert_equal(file_extension("a/b/main.go"), "go")
    assert_equal(file_extension("README"), "")


def test_remove_frontmatter() raises:
    """GLOW-003."""
    assert_equal(remove_frontmatter("---\ntitle: x\n---\n# Hi\n"), "# Hi\n")
    assert_equal(remove_frontmatter("---\n\ntitle: x\n---\nbody"), "body")
    assert_equal(remove_frontmatter("# Hi\n"), "# Hi\n")
    assert_equal(remove_frontmatter("---\nno close\n"), "---\nno close\n")


def test_expand_path() raises:
    """GLOW-004."""
    assert_equal(expand_path("$HOME/x"), expand_path("~/x"))
    assert_true(expand_path("~/x").startswith("/"))
    assert_equal(expand_path("${HOME}/y"), expand_path("$HOME/y"))
    assert_equal(expand_path("plain/relative.md"), "plain/relative.md")


def test_readme_repo() raises:
    """GLOW-005/006."""
    var a = readme_repo("github://charmbracelet/glow")
    assert_equal(a[0], "github.com")
    assert_equal(a[1], "charmbracelet/glow")
    var b = readme_repo("https://github.com/charmbracelet/glow")
    assert_equal(b[1], "charmbracelet/glow")
    var c = readme_repo("gitlab://owner/proj")
    assert_equal(c[0], "gitlab.com")
    var d = readme_repo("https://example.com/x/y.md")
    assert_equal(d[0], "")
    assert_equal(
        readme_api_url("github.com", "o/r"),
        "https://api.github.com/repos/o/r/readme",
    )


def test_parse_download_url() raises:
    """GLOW-007."""
    var js = '{"name":"README.md","download_url":"https:\\/\\/x\\/README.md"}'
    assert_equal(parse_download_url(js), "https://x/README.md")
    assert_equal(parse_download_url("{}"), "")


def test_is_url() raises:
    """GLOW-008."""
    assert_true(is_url("https://example.com/a.md"))
    assert_true(is_url("ftp://x/y"))
    assert_false(is_url("file.md"))
    assert_false(is_url("/abs/path.md"))
    assert_false(is_url("://nope"))


def test_entry_title() raises:
    """GLOW-011."""
    assert_equal(entry_title("a/b.md", _lines_of("# Hello ##\nbody")), "Hello")
    assert_equal(entry_title("a/b.md", _lines_of("text first\n# Later")), "b.md")
    assert_equal(entry_title("x.md", _lines_of("---\n# T")), "T")


def _snapshot() -> Dict[String, List[String]]:
    var d = Dict[String, List[String]]()
    var root = List[String]()
    root.append("b.md")
    root.append("a.md")
    root.append(".hidden.md")
    root.append("code.go")
    root.append("sub")
    root.append(".git")
    d["."] = root^
    var sub = List[String]()
    sub.append("c.markdown")
    d["./sub"] = sub^
    var git = List[String]()
    git.append("config")
    d["./.git"] = git^
    return d^


def test_collect_and_filter() raises:
    """GLOW-012/013/014."""
    var entries = collect_markdown(".", _snapshot(), False)
    assert_equal(len(entries), 3)
    assert_equal(entries[0].path, "./a.md")
    assert_equal(entries[2].path, "./sub/c.markdown")
    var all = collect_markdown(".", _snapshot(), True)
    assert_equal(len(all), 5)
    var f = filter_entries(entries, "SUB")
    assert_equal(len(f), 1)
    assert_equal(f[0].path, "./sub/c.markdown")
    assert_equal(len(filter_entries(entries, "")), 3)


def test_find_next_line() raises:
    """GLOW-015."""
    var lines = _lines_of("alpha\nbeta\nGamma\ndelta")
    assert_equal(find_next_line(lines, "gamma", 0), 2)
    assert_equal(find_next_line(lines, "alpha", 1), 0)
    assert_equal(find_next_line(lines, "zzz", 0), -1)
    assert_equal(find_next_line(lines, "", 0), -1)


def test_preserve_new_lines_render() raises:
    """GLAM-306: preserved soft breaks stay on separate lines."""
    var opts = RenderOptions(0, "notty", False)
    opts.preserve_new_lines = True
    var out = strip_ansi(render_markdown("one\ntwo\n", opts))
    var kept = False
    for ln in out.split("\n"):
        if String(ln).strip() == "one":
            kept = True
    assert_true(kept)
    var plain = strip_ansi(
        render_markdown("one\ntwo\n", RenderOptions(0, "notty", False))
    )
    # Without preservation the soft break joins onto one wrapped line.
    var joined = plain.replace("\n", " ")
    assert_true("one two" in joined)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
