package main

import (
	"fmt"
	"strings"
	"time"

	"charm.land/bubbles/v2/key"
	"charm.land/bubbles/v2/list"
	"charm.land/bubbles/v2/spinner"
	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
)

type fruit struct{ title, desc string }

func (f fruit) Title() string       { return f.title }
func (f fruit) Description() string { return f.desc }
func (f fruit) FilterValue() string { return f.title }

var fruitNames = []string{"Apple", "Apricot", "Avocado", "Banana", "Blackberry", "Blueberry", "Cherry", "Clementine",
	"Coconut", "Cranberry", "Date", "Dragonfruit", "Elderberry", "Fig", "Grape", "Grapefruit", "Guava", "Kiwi",
	"Lemon", "Lime", "Lychee", "Mango", "Melon", "Nectarine", "Papaya"}

func fruits(n int) []list.Item {
	var out []list.Item
	for i := 0; i < n; i++ {
		name := fruitNames[i%len(fruitNames)]
		out = append(out, fruit{name, fmt.Sprintf("Fruit number %d, a %s", i+1, strings.ToLower(name))})
	}
	return out
}

func newList(n, w, h int) list.Model {
	l := list.New(fruits(n), list.NewDefaultDelegate(), w, h)
	l.Title = "Fruits"
	l.SetSize(w, h) // as an app does on WindowSizeMsg; New alone leaves the help width unlimited
	return l
}

// runFilterCmd executes the commands in cmd's batch tree concurrently and
// returns the FilterMatchesMsg among their results (other commands, such as
// cursor blinks, finish on their own timers and are discarded).
func runFilterCmd(cmd tea.Cmd) (list.FilterMatchesMsg, bool) {
	var leaves []tea.Cmd
	var walk func(c tea.Cmd)
	walk = func(c tea.Cmd) {
		if c == nil {
			return
		}
		leaves = append(leaves, c)
	}
	walk(cmd)
	ch := make(chan tea.Msg, 64)
	pending := 0
	var start func(c tea.Cmd)
	start = func(c tea.Cmd) {
		pending++
		go func() { ch <- c() }()
	}
	for _, c := range leaves {
		start(c)
	}
	for pending > 0 {
		msg := <-ch
		pending--
		if sub := cmdSlice(msg); sub != nil {
			for _, c := range sub {
				if c != nil {
					start(c)
				}
			}
			continue
		}
		if fm, ok := msg.(list.FilterMatchesMsg); ok {
			return fm, true
		}
	}
	return nil, false
}

// listUpdate delivers msg and, if the update produced a filter command, runs
// it and delivers the FilterMatchesMsg too (as the runtime would).
func listUpdate(l list.Model, msg tea.Msg, wantFilter bool) list.Model {
	l, cmd := l.Update(msg)
	if wantFilter {
		if fm, ok := runFilterCmd(cmd); ok {
			l, _ = l.Update(fm)
		}
	}
	return l
}

type listStep struct {
	Step        string `json:"step"`
	FilterState string `json:"filter_state"`
	FilterValue string `json:"filter_value"`
	Index       int    `json:"index"`
	Page        int    `json:"page"`
	Visible     int    `json:"visible_items"`
	View        string `json:"view_plain"`
}

func listSnap(step string, l list.Model) listStep {
	return listStep{step, l.FilterState().String(), l.FilterValue(), l.Index(), l.Paginator.Page, len(l.VisibleItems()), stripANSI(l.View())}
}

func genList() {
	const rv = "CMP-LST-001,CMP-LST-003,CMP-LST-034,CMP-LST-035,CMP-LST-036,CMP-LST-037,CMP-LST-038,CMP-LST-039,CMP-LST-041,CMP-LST-042,CMP-LST-043"
	for _, n := range []int{0, 1, 25} {
		l := newList(n, 40, 20)
		viewPlain(fmt.Sprintf("list/default_%02d_items_40x20", n), l.View(), rv, fmt.Sprintf("default delegate, %d items, 40x20, title \"Fruits\"", n))
	}
	l := list.New(fruits(25), list.NewDefaultDelegate(), 40, 20)
	viewPlain("list/new_without_setsize_25_items", l.View(), rv, "list.New(…, 40, 20) without SetSize: help width stays 0 (unlimited), title \"List\"")
	l = newList(25, 40, 20)
	l.Select(7)
	viewPlain("list/default_25_items_selected_7", l.View(), rv+",CMP-LST-011", "Select(7): second page, third row")
	l.Help.ShowAll = true
	viewPlain("list/help_full", l.View(), "CMP-LST-033,CMP-LST-039", "full help shown (Help.ShowAll)")
	l = newList(25, 40, 20)
	l, _ = l.Update(kp("?"))
	viewPlain("list/help_full_via_key", l.View(), "CMP-LST-024,CMP-LST-033", "'?' toggles full help")
	l = newList(25, 40, 12)
	viewPlain("list/narrow_height_12", l.View(), "CMP-LST-007,CMP-LST-037", "height 12: fewer items per page, more pages")
	l = newList(25, 24, 20)
	viewPlain("list/narrow_width_24", l.View(), "CMP-LST-037,CMP-LST-042", "width 24: titles/descriptions truncated, pagination dots fall back to arabic when too wide")
	d := list.NewDefaultDelegate()
	d.ShowDescription = false
	d.SetSpacing(0)
	l = list.New(fruits(25), d, 40, 14)
	l.Title = "Compact"
	viewPlain("list/compact_no_description", l.View(), "CMP-LST-037,CMP-LST-038,CMP-LST-040", "delegate without descriptions and spacing 0 (pagination gets top margin)")

	// Explicit styles, independent of the default theme.
	l = newList(6, 40, 14)
	is := list.NewDefaultItemStyles(true)
	is.NormalTitle = lipgloss.NewStyle().Foreground(lipgloss.Color("#f7f1ff")).Padding(0, 0, 0, 2)
	is.NormalDesc = is.NormalTitle.Foreground(lipgloss.Color("#8b888f"))
	is.SelectedTitle = lipgloss.NewStyle().Border(lipgloss.NormalBorder(), false, false, false, true).BorderForeground(lipgloss.Color("#948ae3")).Foreground(lipgloss.Color("#948ae3")).Padding(0, 0, 0, 1)
	is.SelectedDesc = is.SelectedTitle.Foreground(lipgloss.Color("#8b888f"))
	is.FilterMatch = lipgloss.NewStyle().Underline(true).Foreground(lipgloss.Color("#fce566"))
	ed := list.NewDefaultDelegate()
	ed.Styles = is
	l.SetDelegate(ed)
	l.Styles.Title = lipgloss.NewStyle().Background(lipgloss.Color("#5ad4e6")).Foreground(lipgloss.Color("#222222")).Padding(0, 1)
	view("list/explicit_styles", l.View(), "CMP-LST-041,CMP-LST-043,CMP-CORE-015", "explicit delegate and title styles")
	l.SetFilterText("ap")
	view("list/explicit_styles_filter_applied", l.View(), "CMP-LST-043", "explicit styles, filter \"ap\" applied: matched runes styled via StyleRunes")

	// Filtering flow through Update.
	l = newList(25, 40, 20)
	steps := []listStep{listSnap("initial", l)}
	l = listUpdate(l, kp("/"), false)
	steps = append(steps, listSnap("/ (start filtering, empty filter)", l))
	viewPlain("list/filtering_empty", l.View(), "CMP-LST-024,CMP-LST-035,CMP-LST-036,CMP-LST-043", "'/' pressed: filter input shown, all items dimmed")
	for _, r := range "ap" {
		l = listUpdate(l, kp(string(r)), true)
		steps = append(steps, listSnap("type "+string(r), l))
	}
	viewPlain("list/filtering_matches", l.View(), "CMP-LST-017,CMP-LST-018,CMP-LST-027,CMP-LST-036", "typing \"ap\" while filtering: fuzzy matches with matched runes highlighted")
	l = listUpdate(l, kp("down"), false)
	steps = append(steps, listSnap("down while filtering (AcceptWhileFiltering key)", l))
	l = listUpdate(l, kp("enter"), false)
	steps = append(steps, listSnap("enter (accept)", l))
	viewPlain("list/filter_applied", l.View(), "CMP-LST-026,CMP-LST-036", "filter \"ap\" applied: status shows “ap” prefix and filtered count")
	l = listUpdate(l, kp("down"), false)
	steps = append(steps, listSnap("down", l))
	l = listUpdate(l, kp("esc"), false)
	steps = append(steps, listSnap("esc (clear filter)", l))
	l = listUpdate(l, kp("/"), false)
	for _, r := range "zzq" {
		l = listUpdate(l, kp(string(r)), true)
	}
	steps = append(steps, listSnap("/ zzq", l))
	viewPlain("list/filtering_nothing_matched", l.View(), "CMP-LST-036,CMP-LST-038", "filter \"zzq\" while filtering: \"Nothing matched\"")
	l = listUpdate(l, kp("enter"), false)
	steps = append(steps, listSnap("enter with no matches (resets)", l))
	l = listUpdate(l, kp("/"), false)
	l = listUpdate(l, kp("esc"), false)
	steps = append(steps, listSnap("/ esc (cancel)", l))
	putJSON("list/filter_flow", steps, "CMP-LST-004,CMP-LST-005,CMP-LST-019,CMP-LST-020,CMP-LST-021,CMP-LST-022,CMP-LST-024,CMP-LST-026,CMP-LST-027",
		"filtering driven by key presses (filter commands executed): state, index, visible count, stripped view after each step")

	// Ranking.
	type rk struct {
		Term  string      `json:"term"`
		Ranks []list.Rank `json:"default_filter"`
		Unsrt []list.Rank `json:"unsorted_filter"`
	}
	var rks []rk
	targets := fruitNames
	for _, term := range []string{"a", "ap", "an", "berry", "ry", "xyz", "Gr", "ee"} {
		rks = append(rks, rk{term, list.DefaultFilter(term, targets), list.UnsortedFilter(term, targets)})
	}
	putJSON("list/fuzzy_filter_ranks", map[string]any{"targets": targets, "cases": rks}, "CMP-LST-017",
		"DefaultFilter (sahilm/fuzzy v0.1.3 Find, stable by score) and UnsortedFilter: indexes and matched rune indexes")

	// Status bar variants.
	l = newList(1, 40, 10)
	viewPlain("list/status_one_item", l.View(), "CMP-LST-036", "status bar \"1 item\" (singular)")
	l = newList(3, 40, 10)
	l.SetStatusBarItemName("fruit", "fruits")
	l.SetFilterText("ch")
	viewPlain("list/status_custom_name_filtered", l.View(), "CMP-LST-031,CMP-LST-036", "custom item names with a filter applied")
	l = newList(25, 40, 20)
	l.SetFilterText("a very long filter text")
	viewPlain("list/status_long_filter_truncated", l.View(), "CMP-LST-036", "applied filter longer than 10 cells truncated with …")
	l = newList(0, 40, 10)
	l.SetStatusBarItemName("fruit", "fruits")
	viewPlain("list/no_items_custom_name", l.View(), "CMP-LST-036,CMP-LST-038", "no items: \"No fruits\" status and \"No fruits.\" body")

	// Spinner left/right and status message.
	l = newList(5, 40, 14)
	l.SetSpinner(spinner.Dot)
	_ = l.StartSpinner()
	viewPlain("list/spinner_left", l.View(), "CMP-LST-029,CMP-LST-035", "spinner shown left of the title (title bar left padding fits it)")
	l.Styles.TitleBar = lipgloss.NewStyle().Padding(0, 0, 1, 0)
	viewPlain("list/spinner_right", l.View(), "CMP-LST-035", "title bar without left padding: spinner rendered right-aligned")
	l = newList(5, 40, 14)
	_ = l.NewStatusMessage("Added Apple")
	viewPlain("list/status_message", l.View(), "CMP-LST-028,CMP-LST-035", "status message shown after the title")
	l = newList(5, 30, 14)
	_ = l.NewStatusMessage("A status message far too long for the title bar")
	viewPlain("list/status_message_truncated", l.View(), "CMP-LST-035", "status message truncated with … to the title bar width")

	// Infinite scrolling and paging.
	for _, inf := range []bool{false, true} {
		l = newList(7, 40, 14)
		l.InfiniteScrolling = inf
		steps := []listStep{listSnap("initial", l)}
		for _, k := range strings.Fields("up k down down down down down down down down l h G g end home") {
			l = listUpdate(l, kp(k), false)
			steps = append(steps, listSnap(k, l))
		}
		name := "list/navigation_finite"
		if inf {
			name = "list/navigation_infinite"
		}
		putJSON(name, steps, "CMP-LST-008,CMP-LST-009,CMP-LST-010,CMP-LST-011,CMP-LST-024",
			fmt.Sprintf("7 items, InfiniteScrolling=%v: cursor/page after navigation keys", inf))
	}

	// Additional help keys, disabled quit, show flags.
	l = newList(3, 50, 12)
	l.AdditionalShortHelpKeys = func() []key.Binding {
		return []key.Binding{key.NewBinding(key.WithKeys("a"), key.WithHelp("a", "add"))}
	}
	l.DisableQuitKeybindings()
	viewPlain("list/additional_help_no_quit", l.View(), "CMP-LST-006,CMP-LST-032", "AdditionalShortHelpKeys plus DisableQuitKeybindings")
	l = newList(3, 40, 12)
	l.SetShowTitle(false)
	l.SetShowStatusBar(false)
	l.SetShowHelp(false)
	l.SetShowPagination(false)
	viewPlain("list/all_chrome_hidden", l.View(), "CMP-LST-031,CMP-LST-034", "title, status bar, help and pagination hidden")
	l.SetFilteringEnabled(false)
	viewPlain("list/all_chrome_hidden_no_filtering", l.View(), "CMP-LST-034", "same with filtering disabled (no title row at all)")

	// Key enablement table.
	type kb struct {
		State string   `json:"state"`
		On    []string `json:"enabled"`
	}
	enabled := func(state string, l list.Model) kb {
		var on []string
		for _, b := range dumpKeyMap(l.KeyMap) {
			if b.Enabled {
				on = append(on, b.Field)
			}
		}
		return kb{state, on}
	}
	var kbs []kb
	kbs = append(kbs, enabled("no items", newList(0, 40, 20)))
	kbs = append(kbs, enabled("5 items, one page", newList(5, 40, 20)))
	kbs = append(kbs, enabled("25 items, several pages", newList(25, 40, 20)))
	l = newList(25, 40, 20)
	l = listUpdate(l, kp("/"), false)
	kbs = append(kbs, enabled("filtering, empty text", l))
	l = listUpdate(l, kp("a"), true)
	kbs = append(kbs, enabled("filtering, text \"a\"", l))
	l = listUpdate(l, kp("enter"), false)
	kbs = append(kbs, enabled("filter applied", l))
	putJSON("list/key_enablement", kbs, "CMP-LST-004,CMP-LST-005", "which KeyMap bindings are enabled in each list state")

	_ = time.Second
}
