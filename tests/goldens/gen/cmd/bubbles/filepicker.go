package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"

	"charm.land/bubbles/v2/filepicker"
	tea "charm.land/bubbletea/v2"
)

// fixture builds a fixed directory tree under a fresh temp dir and returns
// its path. Names, modes and sizes are fixed; directory sizes are
// filesystem-dependent, so scenarios that list real directories hide sizes.
func fpFixture() string {
	root, err := os.MkdirTemp("", "bubbles-fp-")
	check(err)
	mk := func(rel string, size int64, mode os.FileMode) {
		p := filepath.Join(root, rel)
		check(os.MkdirAll(filepath.Dir(p), 0o755))
		f, err := os.Create(p)
		check(err)
		check(f.Truncate(size))
		check(f.Close())
		check(os.Chmod(p, mode))
	}
	dir := func(rel string) {
		check(os.MkdirAll(filepath.Join(root, rel), 0o755))
		check(os.Chmod(filepath.Join(root, rel), 0o755))
	}
	// tree/: mixed listing.
	dir("tree/alpha")
	dir("tree/beta")
	dir("tree/.hiddendir")
	mk("tree/alpha/inner.go", 12, 0o644)
	mk("tree/alpha/notes.md", 999, 0o600)
	mk("tree/README.md", 1000, 0o644)
	mk("tree/main.go", 12000, 0o644)
	mk("tree/script.sh", 999, 0o755)
	mk("tree/.env", 0, 0o600)
	mk("tree/Zeta.txt", 1_200_000, 0o444)
	mk("tree/image.png", 4100, 0o644)
	check(os.Symlink("alpha", filepath.Join(root, "tree/link-to-dir")))
	check(os.Symlink("main.go", filepath.Join(root, "tree/link-to-file")))
	// files/: files and symlinks only, so every size is deterministic.
	mk("files/a-empty", 0, 0o644)
	mk("files/b-999", 999, 0o644)
	mk("files/c-1000", 1000, 0o644)
	mk("files/d-12000", 12000, 0o640)
	mk("files/e-1200000", 1_200_000, 0o600)
	mk("files/f-exec", 2_500_000, 0o755)
	check(os.Symlink("b-999", filepath.Join(root, "files/g-link")))
	dir("empty")
	return root
}

func fpLoad(m filepicker.Model) filepicker.Model {
	msg := m.Init()()
	m, _ = m.Update(msg)
	return m
}

// fpUpdate delivers msg and, if a directory read was requested, performs it
// (a synchronous os.ReadDir, no timers) and delivers the result.
func fpUpdate(m filepicker.Model, msg tea.Msg) filepicker.Model {
	m, cmd := m.Update(msg)
	if cmd != nil {
		m, _ = m.Update(cmd())
	}
	return m
}

func genFilepicker() {
	root := fpFixture()
	defer os.RemoveAll(root)
	wd, err := os.Getwd()
	check(err)
	check(os.Chdir(root))
	defer func() { check(os.Chdir(wd)) }()

	base := func(dir string) filepicker.Model {
		m := filepicker.New()
		m.CurrentDirectory = dir
		return m
	}
	m := base("files")
	m.AutoHeight = false
	m.SetHeight(10)
	m = fpLoad(m)
	viewPlain("filepicker/files_sizes_permissions", m.View(), "CMP-FP-001,CMP-FP-004,CMP-FP-005,CMP-FP-013,CMP-FP-014",
		"files/symlink only: FileMode strings and humanize sizes (0B 999B 1.0kB 12kB 1.2MB 2.5MB), symlink → target; Linux modes")

	m = base("tree")
	m.ShowSize = false
	m.AutoHeight = false
	m.SetHeight(12)
	m = fpLoad(m)
	viewPlain("filepicker/tree_no_size", m.View(), "CMP-FP-005,CMP-FP-006,CMP-FP-013",
		"mixed dir (ShowSize=false: directory sizes are filesystem-dependent): dirs first, byte-order names, hidden entries dropped, symlinks to dir/file")
	m.ShowHidden = true
	m = fpLoad(m)
	viewPlain("filepicker/tree_show_hidden", m.View(), "CMP-FP-005,CMP-FP-006", "ShowHidden=true lists dot entries")
	m = base("tree")
	m.ShowSize = false
	m.ShowPermissions = false
	m.AllowedTypes = []string{".go", ".md"}
	m.AutoHeight = false
	m.SetHeight(12)
	m = fpLoad(m)
	viewPlain("filepicker/tree_allowed_types", m.View(), "CMP-FP-013,CMP-FP-015", "AllowedTypes .go/.md: other files rendered disabled, no permissions or sizes")
	m = fpUpdate(m, kp("G"))
	viewPlain("filepicker/tree_allowed_types_last_selected", m.View(), "CMP-FP-013,CMP-FP-015", "last entry (disabled file) highlighted: DisabledCursor + DisabledSelected")

	m = base("empty")
	m.AutoHeight = false
	m.SetHeight(3)
	m = fpLoad(m)
	viewPlain("filepicker/empty_directory", m.View(), "CMP-FP-004,CMP-FP-012", "empty directory: \"Bummer. No Files Found.\" at model height 3")

	// Read error: upstream drops errorMsg (CMP-FP-020 Deviation, additive).
	m = base("does-not-exist")
	m.AutoHeight = false
	m.SetHeight(2)
	msg := m.Init()()
	m, cmd := m.Update(msg)
	putJSON("filepicker/read_error_dropped_upstream", map[string]any{"msg_type": fmt.Sprintf("%T", msg), "returned_cmd": cmd != nil, "view": stripANSI(m.View())},
		"CMP-FP-020,DEVIATION", "UPSTREAM behaviour: reading a missing directory yields an errorMsg that Update ignores (empty-directory view); the port MAY surface it via an err field (Deviation)")

	// Navigation with a window size.
	type st struct {
		Step        string `json:"step"`
		CurrentDir  string `json:"current_directory"`
		Highlighted string `json:"highlighted_path"`
		Path        string `json:"path"`
		DidSelect   bool   `json:"did_select_file"`
		SelectPath  string `json:"did_select_path"`
		DidDisabled bool   `json:"did_select_disabled_file"`
		Height      int    `json:"height"`
		View        string `json:"view_plain"`
	}
	m = base("tree")
	m.ShowSize = false
	m.AllowedTypes = []string{".go", ".md"}
	m = fpLoad(m)
	m = fpUpdate(m, tea.WindowSizeMsg{Width: 60, Height: 9})
	snap := func(step string, msg tea.Msg) st {
		ok, p := m.DidSelectFile(msg)
		dis, _ := m.DidSelectDisabledFile(msg)
		return st{step, m.CurrentDirectory, m.HighlightedPath(), m.Path, ok, p, dis, m.Height(), stripANSI(m.View())}
	}
	steps := []st{snap("WindowSize 60x9 (height 4)", nil)}
	for _, k := range strings.Fields("j j j j j k G g J K down ctrl+n up ctrl+p pgdown pgup") {
		m = fpUpdate(m, kp(k))
		steps = append(steps, snap(k, kp(k)))
	}
	m = fpUpdate(m, kp("l"))
	steps = append(steps, snap("l (open alpha)", kp("l")))
	m = fpUpdate(m, kp("j"))
	steps = append(steps, snap("j", kp("j")))
	m = fpUpdate(m, kp("enter"))
	steps = append(steps, snap("enter (select notes.md)", kp("enter")))
	m = fpUpdate(m, kp("h"))
	steps = append(steps, snap("h (back, restores selection)", kp("h")))
	for _, k := range strings.Fields("j j j j") {
		m = fpUpdate(m, kp(k))
	}
	steps = append(steps, snap("j×4", nil))
	m = fpUpdate(m, kp("enter"))
	steps = append(steps, snap("enter on a disabled file", kp("enter")))
	m = fpUpdate(m, kp("backspace"))
	steps = append(steps, snap("backspace at \"tree\" goes to \".\"", kp("backspace")))
	m = fpUpdate(m, kp("esc"))
	steps = append(steps, snap("esc at \".\" stays \".\"", kp("esc")))
	putJSON("filepicker/navigation", steps, "CMP-FP-003,CMP-FP-007,CMP-FP-008,CMP-FP-009,CMP-FP-010,CMP-FP-011,CMP-FP-015,CMP-FP-016,CMP-FP-018,CMP-FP-019",
		"keys over the fixture with WindowSizeMsg height 9 (AutoHeight → 4 rows); relative paths; DidSelectFile/DidSelectDisabledFile per key")

	// Navigate without a window size (TestNavigateWithoutWindowSize).
	m = base("tree")
	m.ShowSize = false
	m.DirAllowed = true
	m = fpLoad(m)
	steps = []st{snap("no WindowSizeMsg", nil)}
	m = fpUpdate(m, kp("l"))
	steps = append(steps, snap("l into alpha", kp("l")))
	m = fpUpdate(m, kp("h"))
	m = fpUpdate(m, kp("enter"))
	steps = append(steps, snap("h, enter on alpha with DirAllowed (selects and descends)", kp("enter")))
	putJSON("filepicker/no_window_size", steps, "CMP-FP-011,CMP-FP-017", "navigation into a directory without a WindowSizeMsg still renders entries; DirAllowed selection")
}
