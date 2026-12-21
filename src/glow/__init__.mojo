"""tui.glow: the markdown reader library (Charm glow).

Source resolution, frontmatter handling, directory listing and pager
search as pure helpers; the `glow` CLI in cmd/glow drives them over
`tui.glamour`, `tui.huh` and the viewport. Upstream Go (glow's
main.go/utils/ui) is read for behaviour only.

Requirements (each pinned by a test with the same id):

- GLOW-001: `is_markdown_file` classification (no extension = markdown).
- GLOW-002: `wrap_code_block` fenced rendering for code sources.
- GLOW-003: leading YAML frontmatter is stripped.
- GLOW-004: `expand_path` expands `~` and `$VAR`/`${VAR}`.
- GLOW-005: `github://`, `gitlab://` and forge URLs resolve to
  (host, owner/repo).
- GLOW-006: README API URL shape `api.<host>/repos/<o>/<r>/readme`.
- GLOW-007: `download_url` extraction from the API reply JSON.
- GLOW-008: `is_url` scheme validation.
- GLOW-011: entry titles prefer the first H1, else the file name.
- GLOW-012: listings sort by path.
- GLOW-013: listing filter matches path/title case-insensitively.
- GLOW-014: snapshot collection skips hidden entries (unless show-all)
  and `.git`, keeps markdown (all files when show-all).
- GLOW-015: pager search finds the next matching line, wrapping once.
"""

from tui.glow.source import (
    expand_path,
    file_extension,
    is_markdown_file,
    is_url,
    parse_download_url,
    readme_api_url,
    readme_repo,
    remove_frontmatter,
    wrap_code_block,
)
from tui.glow.listing import (
    DocEntry,
    collect_markdown,
    entry_title,
    filter_entries,
    find_next_line,
    is_directory,
    sort_entries,
)
