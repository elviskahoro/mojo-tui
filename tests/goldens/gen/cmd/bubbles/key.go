package main

import (
	"reflect"

	"charm.land/bubbles/v2/filepicker"
	"charm.land/bubbles/v2/key"
	"charm.land/bubbles/v2/list"
	"charm.land/bubbles/v2/paginator"
	"charm.land/bubbles/v2/table"
	"charm.land/bubbles/v2/textarea"
	"charm.land/bubbles/v2/textinput"
	"charm.land/bubbles/v2/tree"
	"charm.land/bubbles/v2/viewport"
)

type bindingJSON struct {
	Field   string   `json:"field"`
	Keys    []string `json:"keys"`
	KeysNil bool     `json:"keys_nil"`
	HelpKey string   `json:"help_key"`
	Help    string   `json:"help_desc"`
	Enabled bool     `json:"enabled"`
}

func describeBinding(field string, b key.Binding) bindingJSON {
	keys := b.Keys()
	out := bindingJSON{Field: field, Keys: keys, KeysNil: keys == nil, HelpKey: b.Help().Key, Help: b.Help().Desc, Enabled: b.Enabled()}
	if out.Keys == nil {
		out.Keys = []string{}
	}
	return out
}

// dumpKeyMap lists every key.Binding field of a KeyMap struct in declaration order.
func dumpKeyMap(km any) []bindingJSON {
	v := reflect.ValueOf(km)
	t := v.Type()
	var out []bindingJSON
	bt := reflect.TypeOf(key.Binding{})
	for i := 0; i < t.NumField(); i++ {
		f := t.Field(i)
		if f.Type != bt || !f.IsExported() {
			continue
		}
		out = append(out, describeBinding(f.Name, v.Field(i).Interface().(key.Binding)))
	}
	return out
}

func genKey() {
	// Default key maps (5.3 "Every DefaultKeyMap() table").
	maps := []struct {
		name string
		km   any
		reqs string
	}{
		{"filepicker", filepicker.DefaultKeyMap(), "CMP-FP-003"},
		{"list", list.DefaultKeyMap(), "CMP-LST-002"},
		{"paginator", paginator.DefaultKeyMap(), "CMP-PAG-002"},
		{"table", table.DefaultKeyMap(), "CMP-TBL-002"},
		{"textarea", textarea.DefaultKeyMap(), "CMP-TA-002"},
		{"textinput", textinput.DefaultKeyMap(), "CMP-TI-003"},
		{"tree", tree.DefaultKeyMap(), "CMP-TREE-009"},
		{"viewport", viewport.DefaultKeyMap(), "CMP-VP-003"},
	}
	for _, m := range maps {
		putJSON("key/default_keymap/"+m.name, dumpKeyMap(m.km), m.reqs+",CMP-KEY-002,CMP-KEY-003",
			m.name+".DefaultKeyMap(): every key.Binding field in declaration order with keys, help and Enabled()")
	}

	// Binding construction and enablement (CMP-KEY-001..006).
	type state struct {
		Case string      `json:"case"`
		B    bindingJSON `json:"binding"`
	}
	var states []state
	add := func(name string, b key.Binding) { states = append(states, state{name, describeBinding("", b)}) }
	add("zero Binding{}", key.Binding{})
	add("NewBinding()", key.NewBinding())
	add("NewBinding(WithKeys())", key.NewBinding(key.WithKeys()))
	add("NewBinding(WithKeys(\"k\",\"up\"), WithHelp(\"↑/k\",\"up\"))", key.NewBinding(key.WithKeys("k", "up"), key.WithHelp("↑/k", "up")))
	add("WithKeys(\"a\") then WithKeys(\"b\") (replaces)", key.NewBinding(key.WithKeys("a"), key.WithKeys("b")))
	add("WithKeys(\"x\"), WithDisabled()", key.NewBinding(key.WithKeys("x"), key.WithDisabled()))
	b := key.NewBinding(key.WithKeys("x"), key.WithDisabled())
	b.SetEnabled(true)
	add("disabled then SetEnabled(true)", b)
	b = key.NewBinding(key.WithKeys("x"), key.WithHelp("x", "ex"))
	b.Unbind()
	add("Unbind()", b)
	b.SetEnabled(true)
	add("Unbind() then SetEnabled(true)", b)
	b = key.NewBinding()
	b.SetKeys("q")
	b.SetHelp("q", "quit")
	add("SetKeys(\"q\") + SetHelp(\"q\",\"quit\")", b)
	putJSON("key/binding_states", states, "CMP-KEY-001,CMP-KEY-002,CMP-KEY-003,CMP-KEY-004,CMP-KEY-005,CMP-KEY-006",
		"key.Binding construction, SetEnabled and Unbind: resulting keys (nil vs empty), help and Enabled()")

	// Matches: key press string forms against bindings (CMP-KEY-007/008, CMP-CORE-007).
	bindings := []struct {
		name string
		b    key.Binding
	}{
		{"enter", key.NewBinding(key.WithKeys("enter"))},
		{"space_word", key.NewBinding(key.WithKeys("space"))},
		{"space_literal", key.NewBinding(key.WithKeys(" "))},
		{"a", key.NewBinding(key.WithKeys("a"))},
		{"A", key.NewBinding(key.WithKeys("A"))},
		{"G_or_shift+g", key.NewBinding(key.WithKeys("G", "shift+g"))},
		{"ctrl+c", key.NewBinding(key.WithKeys("ctrl+c"))},
		{"alt+b", key.NewBinding(key.WithKeys("alt+b"))},
		{"ctrl+shift+left", key.NewBinding(key.WithKeys("ctrl+shift+left"))},
		{"disabled_a", key.NewBinding(key.WithKeys("a"), key.WithDisabled())},
		{"<", key.NewBinding(key.WithKeys("alt+<"))},
	}
	presses := []string{"enter", "space", "a", "A", "G", "shift+g", "ctrl+c", "alt+b", "ctrl+shift+left", "shift+ctrl+left", "alt+<", "tab", "esc", "ctrl+a", "pgdown"}
	type row struct {
		Press   string   `json:"press"`
		String  string   `json:"string"`
		Matches []string `json:"matches"`
	}
	var rows []row
	for _, p := range presses {
		k := kp(p)
		r := row{Press: p, String: k.String(), Matches: []string{}}
		for _, bb := range bindings {
			if key.Matches(k, bb.b) {
				r.Matches = append(r.Matches, bb.name)
			}
		}
		rows = append(rows, r)
	}
	type bdesc struct {
		Name string   `json:"name"`
		Keys []string `json:"keys"`
		On   bool     `json:"enabled"`
	}
	var bd []bdesc
	for _, bb := range bindings {
		bd = append(bd, bdesc{bb.name, bb.b.Keys(), bb.b.Enabled()})
	}
	putJSON("key/matches", map[string]any{"bindings": bd, "presses": rows}, "CMP-KEY-007,CMP-KEY-008,CMP-CORE-007",
		"key.Matches of constructed KeyPressMsgs (Code/Mod/Text as a terminal delivers them) against bindings; String() is the matched form")
}
