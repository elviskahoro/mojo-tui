package main

import (
	"sync"
	"time"
)

// genInput runs one program per input byte string and records the messages
// that reach update (RT-100: every terminal event is translated to its Msg).
func genInput(o *outputs) {
	cases := []struct{ name, in string }{
		{"printable a", "a"},
		{"printable A", "A"},
		{"utf-8 e-acute", "é"},
		{"two cjk runes", "日本"},
		{"ctrl+c byte", "\x03"},
		{"ctrl+a byte", "\x01"},
		{"enter CR", "\r"},
		{"LF", "\n"},
		{"tab", "\t"},
		{"backspace DEL", "\x7f"},
		{"ctrl+h BS", "\x08"},
		{"lone escape (timeout)", "\x1b"},
		{"alt+a", "\x1ba"},
		{"nul ctrl+space", "\x00"},
		{"up CSI A", "\x1b[A"},
		{"up SS3 A", "\x1bOA"},
		{"ctrl+right", "\x1b[1;5C"},
		{"shift+tab", "\x1b[Z"},
		{"home CSI H", "\x1b[H"},
		{"delete", "\x1b[3~"},
		{"pgdown", "\x1b[6~"},
		{"f1 SS3 P", "\x1bOP"},
		{"f5", "\x1b[15~"},
		{"f12 shift", "\x1b[24;2~"},
		{"kitty ctrl+a", "\x1b[97;5u"},
		{"kitty a release", "\x1b[97;1:3u"},
		{"kitty a repeat", "\x1b[97;1:2u"},
		{"kitty shifted alternate", "\x1b[97:65;2u"},
		{"kitty enter", "\x1b[13u"},
		{"modifyOtherKeys ctrl+shift+a", "\x1b[27;6;65~"},
		{"bracketed paste", "\x1b[200~hello\nworld\x1b[201~"},
		{"focus in", "\x1b[I"},
		{"focus out", "\x1b[O"},
		{"sgr left press", "\x1b[<0;10;5M"},
		{"sgr left release", "\x1b[<0;10;5m"},
		{"sgr right press ctrl", "\x1b[<18;1;1M"},
		{"sgr wheel up", "\x1b[<64;3;4M"},
		{"sgr wheel down", "\x1b[<65;3;4M"},
		{"sgr motion no button", "\x1b[<35;2;2M"},
		{"sgr drag left", "\x1b[<32;2;2M"},
		{"x10 left press", "\x1b[M !!"},
		{"kitty flags reply", "\x1b[?3u"},
		{"background color reply", "\x1b]11;rgb:2222/2222/2222\x07"},
		{"foreground color reply", "\x1b]10;rgb:f7f7/f1f1/ffff\x1b\\"},
		{"cursor color reply", "\x1b]12;#948ae3\x07"},
		{"cursor position report", "\x1b[5;10R"},
		{"xtversion reply", "\x1bP>|kitty(0.40.0)\x1b\\"},
		{"xtgettcap RGB reply", "\x1bP1+r524742\x1b\\"},
		{"xtgettcap value reply", "\x1bP1+r436F=323536\x1b\\"},
		{"osc 52 clipboard reply", "\x1b]52;c;aGVsbG8=\x07"},
		{"osc 52 primary reply", "\x1b]52;p;cHJp\x07"},
		{"decrpm 2026 reset", "\x1b[?2026;2$y"},
		{"decrpm 2027 permanently set", "\x1b[?2027;3$y"},
		{"decrpm 1004 not recognized", "\x1b[?1004;0$y"},
		{"primary device attributes", "\x1b[?62;22c"},
		{"unknown csi", "\x1b[9999z"},
	}
	type row struct {
		Case  string   `json:"case"`
		Input string   `json:"input"`
		Msgs  []string `json:"update_msgs"`
		Err   any      `json:"run_error"`
	}
	rows := make([]row, len(cases))
	var wg sync.WaitGroup
	sem := make(chan struct{}, 32)
	for i, c := range cases {
		wg.Add(1)
		go func() {
			defer wg.Done()
			sem <- struct{}{}
			defer func() { <-sem }()
			sc := scenario{rel: "input/" + c.name, initial: spec{content: "log", showLog: true},
				steps: []step{{input: c.in, quiet: 400 * time.Millisecond}}}
			r, err := runScenario(sc)
			if err != nil {
				o.fail("%v", err)
				return
			}
			msgs := r.log
			if msgs == nil {
				msgs = []string{}
			}
			rows[i] = row{Case: c.name, Input: c.in, Msgs: msgs, Err: errString(r.err)}
		}()
	}
	wg.Wait()
	o.json("input/translation.json", rows, "RT-067,RT-100,RT-101,RT-103,RT-104,RT-105,RT-108,RT-110,RT-111,RT-112,RT-113,RT-114",
		"input bytes written to a running Program (TERM=xterm-256color) and the resulting messages delivered to update as '<Go type> <String()>'")
}
