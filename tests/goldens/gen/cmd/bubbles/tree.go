package main

import (
	"fmt"
	"strings"

	"charm.land/bubbles/v2/key"
	"charm.land/bubbles/v2/tree"
	"charm.land/lipgloss/v2"
	ltree "charm.land/lipgloss/v2/tree"
)

func charmTree() *tree.Node {
	return tree.Root("~/charm").Child(
		"ayman",
		tree.Root("bash").Child(tree.Root("tools").Child("zsh", "doom-emacs")),
		tree.Root("carlos").Child(tree.Root("emotes").Child("chefkiss.png", "kekw.png")),
		"maas",
	)
}

func bigTree() *tree.Node {
	root := tree.Root("project")
	for i := 1; i <= 4; i++ {
		d := tree.Root(fmt.Sprintf("dir%d", i))
		for j := 1; j <= 4; j++ {
			d.Child(fmt.Sprintf("file%d_%d.go", i, j))
		}
		root.Child(d)
	}
	return root.Child("LICENSE", "README.md")
}

type treeStep struct {
	Step       string `json:"step"`
	YOffset    int    `json:"y_offset"`
	Selected   string `json:"selected_value"`
	LineOffset int    `json:"selected_line_offset"`
	VPOffset   int    `json:"viewport_y_offset"`
	Size       int    `json:"root_size"`
	View       string `json:"view_plain"`
}

func treeSnap(step string, m tree.Model) treeStep {
	n := m.NodeAtCurrentOffset()
	val, lo := "", -1
	if n != nil {
		val, lo = fmt.Sprint(n.GivenValue()), n.LineOffset()
	}
	return treeStep{step, m.YOffset(), val, lo, m.ViewportYOffset(), m.Root().Size(), stripANSI(m.View())}
}

func monokaiTreeStyles() tree.Styles {
	s := tree.DefaultStyles(true)
	s.NodeStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#f7f1ff"))
	s.SelectedNodeStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#fce566")).Bold(true)
	s.RootNodeStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#5ad4e6"))
	s.ParentNodeStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#948ae3"))
	s.CursorStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#fce566")).PaddingRight(1)
	s.EnumeratorStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c"))
	s.SelectedEnumeratorStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#fce566"))
	s.IndenterStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c"))
	s.OpenIndicatorStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#8b888f"))
	s.HelpStyle = lipgloss.NewStyle().PaddingTop(1)
	return s
}

func genTree() {
	m := tree.New(charmTree(), 70, 13)
	viewPlain("tree/charm_70x13", m.View(), "CMP-TREE-001,CMP-TREE-008,CMP-TREE-010,CMP-TREE-017,CMP-TREE-018,CMP-TREE-022", "upstream TestTree data, 70x13, default styles")
	m.SetStyles(monokaiTreeStyles())
	view("tree/charm_explicit_styles", m.View(), "CMP-TREE-005,CMP-TREE-011", "TestTree data with explicit styles via SetStyles")
	m, _ = m.Update(kp("j"))
	m, _ = m.Update(kp("j"))
	view("tree/charm_explicit_styles_selected_parent", m.View(), "CMP-TREE-005", "explicit styles, a parent node (bash) selected")
	m = tree.New(charmTree(), 70, 20)
	m, _ = m.Update(kp("?"))
	viewPlain("tree/charm_full_help", m.View(), "CMP-TREE-016,CMP-TREE-020", "'?' shows full help")
	m = tree.New(charmTree(), 70, 13)
	m.SetShowHelp(false)
	viewPlain("tree/charm_no_help", m.View(), "CMP-TREE-019", "SetShowHelp(false)")

	// Navigation with scrolling (scrolloff) on a 23-node tree in a short viewport.
	m = tree.New(bigTree(), 40, 12)
	steps := []treeStep{treeSnap("initial", m)}
	for _, k := range strings.Fields("j j j j j j j j j j ctrl+n down k up ctrl+p pgdown pgdown f pgup b d ctrl+d u ctrl+u G g end home space shift+g") {
		m, _ = m.Update(kp(k))
		steps = append(steps, treeSnap(k, m))
	}
	putJSON("tree/navigation_scrolloff", steps, "CMP-TREE-009,CMP-TREE-013,CMP-TREE-014,CMP-TREE-016,CMP-TREE-019",
		"23-node tree, 40x12 (help takes rows): selection, viewport offset and stripped view per key; PageDown's literal \" \" key never matches a space press")

	// Toggle / open / close.
	m = tree.New(bigTree(), 40, 30)
	steps = []treeStep{treeSnap("initial", m)}
	for _, k := range strings.Fields("j enter j j enter h l k left right G enter g enter enter") {
		m, _ = m.Update(kp(k))
		steps = append(steps, treeSnap(k, m))
	}
	putJSON("tree/toggle_open_close", steps, "CMP-TREE-003,CMP-TREE-012,CMP-TREE-015,CMP-TREE-016",
		"enter toggles, h/left close, l/right open the selected node (any kind, including leaves and the root)")
	viewPlain("tree/after_toggles", m.View(), "CMP-TREE-004,CMP-TREE-017", "final state of the toggle sequence (root closed)")

	// Initially closed nodes and custom characters.
	root := tree.Root("root").Child(
		tree.Root("closed").Close().Child("hidden child 1", "hidden child 2"),
		tree.Root("open").Child("visible"),
	)
	m = tree.New(root, 40, 10)
	viewPlain("tree/initially_closed", m.View(), "CMP-TREE-002,CMP-TREE-003,CMP-TREE-004", "a node created closed keeps later children hidden; ▶ indicator")
	m.SetOpenCharacter("-")
	m.SetClosedCharacter("+")
	m.SetCursorCharacter(">")
	m, _ = m.Update(kp("j"))
	viewPlain("tree/custom_characters", m.View(), "CMP-TREE-021", "SetOpen/Closed/CursorCharacter take effect on the next render")
	m.SetCursorCharacter("")
	m, _ = m.Update(kp("j"))
	viewPlain("tree/no_cursor_character", m.View(), "CMP-TREE-017,CMP-TREE-021", "empty cursor character: no cursor column")
	m = tree.New(charmTree(), 50, 14)
	m.Enumerator(ltree.RoundedEnumerator)
	m.Indenter(func(ltree.Children, int) string { return "  " })
	viewPlain("tree/rounded_enumerator_custom_indenter", m.View(), "CMP-TREE-007,CMP-TREE-021", "model Enumerator(RoundedEnumerator) and a two-space Indenter")

	// Multi-line nodes (TestTreeMultiLineNodes data).
	m = tree.New(tree.Root("~/charm").Child("ayman", "two\nlines", tree.Root("bash").Child("zsh", "doom\nemacs"), "maas"), 70, 20)
	steps = []treeStep{treeSnap("initial", m)}
	for i := 0; i < m.Root().Size()-1; i++ {
		m.Down()
		steps = append(steps, treeSnap("Down()", m))
	}
	putJSON("tree/multiline_nodes", steps, "CMP-TREE-006,CMP-TREE-012,CMP-TREE-017", "multi-line nodes: cursor stays on each node's first line (line offsets)")

	// Additional help keys.
	m = tree.New(charmTree(), 70, 16)
	m.SetAdditionalShortHelpKeys(func() []key.Binding {
		return []key.Binding{key.NewBinding(key.WithKeys("a"), key.WithHelp("a", "add"))}
	})
	m.SetAdditionalFullHelpKeys(func() []key.Binding {
		return []key.Binding{key.NewBinding(key.WithKeys("x"), key.WithHelp("x", "delete"))}
	})
	viewPlain("tree/additional_help_short", m.View(), "CMP-TREE-020,CMP-TREE-021", "additional short help keys")
	m, _ = m.Update(kp("?"))
	viewPlain("tree/additional_help_full", m.View(), "CMP-TREE-020", "additional full help group")

	// Empty / nil root and tiny sizes.
	m = tree.New(nil, 20, 5)
	viewPlain("tree/nil_root", m.View(), "CMP-TREE-008,CMP-CORE-011", "New(nil, 20, 5): empty NewNode root")
	m = tree.New(charmTree(), 0, 0)
	viewPlain("tree/zero_size", m.View(), "CMP-CORE-011", "New(tree, 0, 0) does not crash")
}
