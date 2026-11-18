package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"strconv"

	uv "github.com/charmbracelet/ultraviolet"
)

const decodeFormat = "Each case: input {hex (canonical), repr (Go %q)}; legacy = LegacyKeyEncoding bits " +
	"(1 CtrlAt, 2 CtrlI, 4 CtrlM, 8 CtrlOpenBracket, 16 Backspace, 32 Find, 64 Select, 128 FKeys). " +
	"decode = stateless EventDecoder.Decode loop over the input: one step per call with n bytes consumed and the " +
	"event returned (type Ignored = cancelled sequence the scanner drops, Multi = several events). scan = the TerminalReader event scanner " +
	"(lookup table + bracketed paste) over the whole input with expired=false: n bytes consumed and events emitted; " +
	"if bytes remain (scanner is waiting for more input), expired = the result of scanning the remainder with " +
	"expired=true (the escape timeout fired). panic = upstream panicked (recorded, not expected behaviour). Key events carry code, code_name, text, mods, string() and keystroke()."

// writeCases writes {"format": ..., <header>, "cases": [...]} with one case
// per line so large tables stay compact and diffable.
func (g *generator) writeCases(rel, reqs, desc string, header obj, cases []obj) {
	var b bytes.Buffer
	b.WriteString("{\n")
	keys := sortedKeys(header)
	for _, k := range keys {
		fmt.Fprintf(&b, "  %s: %s,\n", strconv.Quote(k), mustJSON(header[k]))
	}
	b.WriteString("  \"cases\": [\n")
	for i, c := range cases {
		b.WriteString("    ")
		b.Write(mustJSON(c))
		if i < len(cases)-1 {
			b.WriteString(",")
		}
		b.WriteString("\n")
	}
	b.WriteString("  ]\n}\n")
	g.writeRaw(rel, b.Bytes(), reqs, desc)
}

func mustJSON(v any) []byte {
	var b bytes.Buffer
	enc := json.NewEncoder(&b)
	enc.SetEscapeHTML(false)
	if err := enc.Encode(v); err != nil {
		fatal(err)
	}
	return bytes.TrimRight(b.Bytes(), "\n")
}

// decodeCase runs both the stateless decoder and the scanner over in.
func decodeCase(flags uv.LegacyKeyEncoding, in []byte) obj {
	dec := uv.EventDecoder{Legacy: flags}
	steps := []obj{}
	buf := in
	for len(buf) > 0 {
		n, ev := dec.Decode(buf)
		steps = append(steps, obj{"n": n, "event": eventJSON(ev)})
		if n <= 0 {
			break
		}
		buf = buf[n:]
	}
	c := obj{"input": bytesJSON(in), "decode": steps, "scan": scanCase(flags, in)}
	if flags != 0 {
		c["legacy"] = int(flags)
	}
	return c
}

func scanCase(flags uv.LegacyKeyEncoding, in []byte) obj {
	sc := newScanner(flags)
	n1, ev1, p1 := sc.scanSafe(in, false)
	o := obj{"n": n1, "events": eventsJSON(ev1)}
	if p1 != "" {
		o["panic"] = p1
		return o
	}
	if n1 < len(in) {
		n2, ev2, p2 := sc.scanSafe(in[n1:], true)
		o["expired"] = obj{"n": n2, "events": eventsJSON(ev2)}
		if p2 != "" {
			o["expired"].(obj)["panic"] = p2
		}
	}
	return o
}

func casesFor(flags uv.LegacyKeyEncoding, inputs []string) []obj {
	out := make([]obj, 0, len(inputs))
	for _, in := range inputs {
		out = append(out, decodeCase(flags, []byte(in)))
	}
	return out
}

func genDecode(g *generator) {
	hdr := func(title string) obj { return obj{"title": title, "format": decodeFormat} }

	// Empty buffer.
	{
		var dec uv.EventDecoder
		n, ev := dec.Decode(nil)
		g.writeJSON("decode/empty.json", obj{"n": n, "event": eventJSON(ev)}, "TERM-031",
			"EventDecoder.Decode of an empty buffer returns (0, nil)")
	}

	// C0 and printable ASCII, single bytes.
	var c0 []string
	for b := 0; b < 0x80; b++ {
		c0 = append(c0, string([]byte{byte(b)}))
	}
	g.writeCases("decode/ascii_bytes.json", "TERM-032,TERM-037,TERM-038,TERM-039,TERM-040,TERM-041,TERM-043",
		"every single byte 0x00-0x7F decoded (controls, space, printable ASCII, DEL)", hdr("single ASCII bytes"), casesFor(0, c0))

	// ESC + byte: alt-modified keys and two-byte introducers.
	var esc []string
	for b := 0; b < 0x80; b++ {
		esc = append(esc, string([]byte{0x1b, byte(b)}))
	}
	esc = append(esc, "\x1b\x1b", "\x1b\x1b\x1b", "\x1b\x1b[A", "\x1b\x1bOA", "\x1b\xc3\xa9", "\x1b\xe2\x98\x83")
	g.writeCases("decode/esc_prefix.json", "TERM-032,TERM-033,TERM-034,TERM-035",
		"ESC followed by every ASCII byte (alt+key, CSI/SS3/OSC/DCS/APC/PM/SOS introducers with nothing after), plus ESC ESC and ESC+UTF-8",
		hdr("ESC prefix"), casesFor(0, esc))

	// High bytes: C1 controls and invalid UTF-8 leads.
	var hi []string
	for b := 0x80; b < 0x100; b++ {
		hi = append(hi, string([]byte{byte(b)}))
	}
	for b := 0x80; b < 0xa0; b++ {
		hi = append(hi, string([]byte{0x1b, byte(b)}))
	}
	g.writeCases("decode/high_bytes.json", "TERM-033,TERM-036,TERM-045",
		"every single byte 0x80-0xFF (C1 controls -> ctrl+alt, 8-bit introducers, invalid UTF-8 leads) and ESC+C1",
		hdr("high bytes"), casesFor(0, hi))

	// UTF-8 and grapheme clusters.
	utf := []string{
		"é", "é", "☃", "日本", "😀", "👍🏽", "👨\u200d👩\u200d👧", "🇯🇵", "🇯🇵🇺🇸", "❤️", "a\u200db", "\u200b",
		"กั", "한", "각", "Ω", "\ufeff", "\U0010FFFF",
		"\xc3", "\xe2\x98", "\xf0\x9f\x98", "\xc3\x28", "\xed\xa0\x80", "\xf4\x90\x80\x80", "\xc0\xaf", "a\xffb",
		"abc", "Hello, 世界", "\x1b😀", "\x1bé",
	}
	g.writeCases("decode/utf8.json", "TERM-044,TERM-045,TERM-034",
		"UTF-8 runes and multi-rune grapheme clusters (one event per cluster, KeyExtended for multi-rune), truncated and invalid UTF-8",
		hdr("UTF-8"), casesFor(0, utf))

	// CSI cursor/function keys with xterm modifiers.
	var csi []string
	for _, f := range "ABCDEFHPQRSZabcd" {
		csi = append(csi, "\x1b["+string(f))
		for m := 1; m <= 16; m++ {
			csi = append(csi, fmt.Sprintf("\x1b[1;%d%c", m, f))
		}
		csi = append(csi, fmt.Sprintf("\x1b[%d%c", 5, f), fmt.Sprintf("\x1b[1;65%c", f), fmt.Sprintf("\x1b[1;129%c", f))
	}
	g.writeCases("decode/csi_letter_keys.json", "TERM-048,TERM-049,TERM-053",
		"CSI A-D/E/F/H/P-S/Z and rxvt a-d with xterm modifier parameters 1-16 (1;5R etc. also probe the F3/CPR ambiguity)",
		hdr("CSI letter keys"), casesFor(0, csi))

	var tilde []string
	for n := 0; n <= 36; n++ {
		tilde = append(tilde, fmt.Sprintf("\x1b[%d~", n))
		for _, m := range []int{2, 3, 5, 8, 9, 16} {
			tilde = append(tilde, fmt.Sprintf("\x1b[%d;%d~", n, m))
		}
		tilde = append(tilde, fmt.Sprintf("\x1b[%d^", n), fmt.Sprintf("\x1b[%d@", n), fmt.Sprintf("\x1b[%d$", n))
	}
	tilde = append(tilde, "\x1b[@", "\x1b[^", "\x1b[~", "\x1b[200~", "\x1b[201~", "\x1b[3;5:1~", "\x1b[3;5:2~", "\x1b[3;5:3~", "\x1b[1;5:3A", "\x1b[1;1:2P")
	g.writeCases("decode/csi_tilde_keys.json", "TERM-050,TERM-051,TERM-064,TERM-081",
		"CSI n ~ VT220 keys 0-36 with modifiers, rxvt ^ @ $ finals, empty-param CSI @ ^ ~, paste markers, kitty event-type sub-params",
		hdr("CSI tilde keys"), casesFor(0, tilde))

	var ss3 []string
	for _, f := range "ABCDEFHPQRSMXjklmnopqrstuvwxyz" {
		ss3 = append(ss3, "\x1bO"+string(f))
		for _, m := range []int{2, 3, 5, 9} {
			ss3 = append(ss3, fmt.Sprintf("\x1bO%d%c", m, f))
		}
	}
	ss3 = append(ss3, "\x1bOz", "\x1bO", "\x8fA", "\x8fP")
	g.writeCases("decode/ss3_keys.json", "TERM-052,TERM-033",
		"SS3 cursor, function and keypad keys with numeric modifier prefixes; 8-bit SS3",
		hdr("SS3 keys"), casesFor(0, ss3))

	// Legacy key encoding flags.
	legacyInputs := []string{
		"\x00", "\x09", "\x0d", "\x1b", "\x7f", "\x08", "\x1b\x00", "\x1b\x09", "\x1b\x0d", "\x1b\x7f", "\x1b\x08",
		"\x1b[1~", "\x1b[4~", "\x1b[1;5~", "\x1b[4;3~", "\x1b[25~", "\x1b[34~", "\x1b[1;2P", "\x1b[1;5P", "\x1b[15;2~", "\x1b[23;5~",
		"\x1b[1;2R", "\x1bO2P", "\x1b[11^", "\x1b[27;5;9~", "\x1b[27;5;13~", "\x1b[27;5;127~",
	}
	flagSets := []struct {
		name string
		f    uv.LegacyKeyEncoding
	}{
		{"none", 0},
		{"ctrl_at", uv.LegacyKeyEncoding(0).CtrlAt(true)},
		{"ctrl_i", uv.LegacyKeyEncoding(0).CtrlI(true)},
		{"ctrl_m", uv.LegacyKeyEncoding(0).CtrlM(true)},
		{"ctrl_open_bracket", uv.LegacyKeyEncoding(0).CtrlOpenBracket(true)},
		{"backspace", uv.LegacyKeyEncoding(0).Backspace(true)},
		{"find", uv.LegacyKeyEncoding(0).Find(true)},
		{"select", uv.LegacyKeyEncoding(0).Select(true)},
		{"fkeys", uv.LegacyKeyEncoding(0).FKeys(true)},
	}
	all := uv.LegacyKeyEncoding(0)
	for _, fs := range flagSets {
		all |= fs.f
	}
	flagSets = append(flagSets, struct {
		name string
		f    uv.LegacyKeyEncoding
	}{"all", all})
	var legacyCases []obj
	var flagBits []obj
	for _, fs := range flagSets {
		for _, c := range casesFor(fs.f, legacyInputs) {
			c["flags_name"] = fs.name
			legacyCases = append(legacyCases, c)
		}
		flagBits = append(flagBits, obj{"name": fs.name, "bits": int(fs.f)})
	}
	g.writeCases("decode/legacy_flags.json", "TERM-037,TERM-038,TERM-039,TERM-042,TERM-050,TERM-058",
		"the same inputs decoded under each LegacyKeyEncoding flag alone and all together (decoder and scanner lookup table)",
		obj{"title": "legacy key encoding flags", "format": decodeFormat, "flag_sets": flagBits}, legacyCases)

	// LegacyKeyEncoding builder methods: set and clear each flag.
	var builder []obj
	for _, m := range []struct {
		name string
		fn   func(uv.LegacyKeyEncoding, bool) uv.LegacyKeyEncoding
	}{
		{"CtrlAt", uv.LegacyKeyEncoding.CtrlAt}, {"CtrlI", uv.LegacyKeyEncoding.CtrlI}, {"CtrlM", uv.LegacyKeyEncoding.CtrlM},
		{"CtrlOpenBracket", uv.LegacyKeyEncoding.CtrlOpenBracket}, {"Backspace", uv.LegacyKeyEncoding.Backspace},
		{"Find", uv.LegacyKeyEncoding.Find}, {"Select", uv.LegacyKeyEncoding.Select}, {"FKeys", uv.LegacyKeyEncoding.FKeys},
	} {
		builder = append(builder, obj{
			"method": m.name, "set_from_0": int(m.fn(0, true)), "clear_from_all": int(m.fn(all, false)),
			"set_from_all": int(m.fn(all, true)), "clear_from_0": int(m.fn(0, false)),
		})
	}
	g.writeJSON("decode/legacy_builder.json", obj{"all": int(all), "methods": builder}, "TERM-042",
		"LegacyKeyEncoding builder methods each set/clear exactly one bit")

	// Kitty keyboard protocol.
	var kitty []string
	codes := []int{97, 65, 49, 32, 13, 9, 27, 127, 8, 1, 0x1F600, 0xE9, 0x110000, 0xD800}
	for c := 57344; c <= 57454; c++ {
		codes = append(codes, c)
	}
	for _, c := range codes {
		kitty = append(kitty, fmt.Sprintf("\x1b[%du", c))
	}
	for _, m := range []int{1, 2, 3, 4, 5, 6, 7, 9, 17, 33, 65, 129, 66, 130, 256} {
		kitty = append(kitty, fmt.Sprintf("\x1b[97;%du", m), fmt.Sprintf("\x1b[57399;%du", m))
	}
	for _, e := range []int{1, 2, 3} {
		kitty = append(kitty, fmt.Sprintf("\x1b[97;1:%du", e), fmt.Sprintf("\x1b[97;5:%du", e), fmt.Sprintf("\x1b[13;1:%du", e),
			fmt.Sprintf("\x1b[57441;2:%du", e), fmt.Sprintf("\x1b[1;1:%dA", e), fmt.Sprintf("\x1b[5;1:%d~", e))
	}
	kitty = append(kitty,
		"\x1b[97:65;2u", "\x1b[97:65:97;2u", "\x1b[97::97;5u", "\x1b[1092::97;5u", "\x1b[97;2;65u", "\x1b[97;1;97u",
		"\x1b[0;;229u", "\x1b[0;;104:105u", "\x1b[97;;65:66u", "\x1b[97;5;97u", "\x1b[97;3u", "\x1b[99;65u", "\x1b[99;129u",
		"\x1b[57399;129u", "\x1b[57400;1u", "\x1b[u", "\x1b[;5u", "\x1b[97;0u",
		"\x1b[?u", "\x1b[?0u", "\x1b[?1u", "\x1b[?3u", "\x1b[?31u", "\x1b[?7;1u",
	)
	g.writeCases("decode/kitty_keyboard.json", "TERM-059,TERM-060,TERM-061,TERM-062,TERM-063,TERM-064,TERM-065",
		"kitty CSI u keys: plain codes, every functional code 57344-57454, modifier bits, event types (repeat/release), shifted/base codes, text field, keyboard-enhancement flag reports",
		hdr("kitty keyboard protocol"), casesFor(0, kitty))

	// xterm modifyOtherKeys.
	var mok []string
	for _, code := range []int{8, 9, 13, 27, 32, 97, 65, 49, 127, 0xE9} {
		for _, m := range []int{1, 2, 3, 5, 6, 8} {
			mok = append(mok, fmt.Sprintf("\x1b[27;%d;%d~", m, code))
		}
	}
	mok = append(mok, "\x1b[27;3~", "\x1b[27;5;97;1~", "\x1b[>4;0m", "\x1b[>4;1m", "\x1b[>4;2m", "\x1b[>4m", "\x1b[>1;2m")
	g.writeCases("decode/modify_other_keys.json", "TERM-055,TERM-056",
		"xterm modifyOtherKeys CSI 27;mod;code~ sequences and XTQMODKEYS replies",
		hdr("modifyOtherKeys"), casesFor(0, mok))

	// SGR mouse.
	var sgr []string
	buttons := []int{0, 1, 2, 3, 4, 8, 16, 20, 28, 32, 33, 34, 35, 51, 64, 65, 66, 67, 68, 72, 80, 96, 128, 129, 130, 131, 160}
	for _, b := range buttons {
		sgr = append(sgr, fmt.Sprintf("\x1b[<%d;10;5M", b), fmt.Sprintf("\x1b[<%d;10;5m", b))
	}
	sgr = append(sgr, "\x1b[<0;1;1M", "\x1b[<0;0;0M", "\x1b[<0;300;200M", "\x1b[<0;10M", "\x1b[<0;10;5;7M", "\x1b[<M",
		"\x1b[<35;1;1m", "\x1b[<0;1000;2000M")
	g.writeCases("decode/mouse_sgr.json", "TERM-070,TERM-071,TERM-072,TERM-077",
		"SGR mouse reports: button byte bits (buttons, shift/alt/ctrl, motion, wheel, extra buttons) with M and m finals, edge coordinates, wrong param counts",
		hdr("SGR mouse"), casesFor(0, sgr))

	var x10 []string
	for _, b := range []int{0, 1, 2, 3, 4, 8, 16, 32, 35, 64, 65, 66, 67, 128, 129} {
		x10 = append(x10, string([]byte{0x1b, '[', 'M', byte(32 + b), byte(32 + 10), byte(32 + 5)}))
	}
	x10 = append(x10, string([]byte{0x1b, '[', 'M', 32, 33, 33}), string([]byte{0x1b, '[', 'M', 32, 255, 255}),
		"\x1b[M", "\x1b[M ", "\x1b[M !", string([]byte{0x1b, '[', 'M', 96, 65, 49}))
	g.writeCases("decode/mouse_x10.json", "TERM-073,TERM-071",
		"X10 mouse CSI M Cb Cx Cy: buttons, release (3), wheel, motion, max coordinates, truncated reports",
		hdr("X10 mouse"), casesFor(0, x10))

	// Focus, color scheme, CPR, terminal replies.
	replies := []string{
		"\x1b[I", "\x1b[O", "\x1b[?997;1n", "\x1b[?997;2n", "\x1b[?997;3n", "\x1b[?996n",
		"\x1b[1;1R", "\x1b[1;5R", "\x1b[1;16R", "\x1b[1;17R", "\x1b[1;18R", "\x1b[2;1R", "\x1b[10;20R", "\x1b[R", "\x1b[5R",
		"\x1b[?10;20R", "\x1b[?10;20;1R", "\x1b[?1;1R",
		"\x1b[?62;1;4c", "\x1b[?1;2c", "\x1b[?c", "\x1b[>1;4000;0c", "\x1b[>0;276;0c", "\x1b[>c", "\x1b[?64:1;2c",
		"\x1bP!|4368726d\x1b\\", "\x1bP!|00000000\x1b\\", "\x1bP!|zz\x1b\\", "\x1bP!|\x1b\\",
		"\x1bP>|kitty(0.36.1)\x1b\\", "\x1bP>|XTerm(390)\x1b\\", "\x1bP>|\x1b\\",
		"\x1bP1+r524742\x1b\\", "\x1bP1+r524742=31\x1b\\", "\x1bP1+r544e=787465726d2d6b69747479\x1b\\", "\x1bP1+r524742=31;544e=6b\x1b\\", "\x1bP0+r524742\x1b\\", "\x1bP1+rzz\x1b\\",
		"\x1b[?2026;1$y", "\x1b[?2026;2$y", "\x1b[?2027;0$y", "\x1b[?2027;3$y", "\x1b[?2027;4$y", "\x1b[4;1$y", "\x1b[?1049$y", "\x1b[2;2$y",
		"\x1b[4;600;800t", "\x1b[6;16;8t", "\x1b[8;24;80t", "\x1b[48;24;80;600;800t", "\x1b[48;24;80t", "\x1b[1t", "\x1b[22;0;0t", "\x1b[3;10;20t", "\x1b[t",
		"\x1b]10;rgb:ffff/0000/ffff\x07", "\x1b]11;rgb:0000/0000/0000\x1b\\", "\x1b]11;rgb:ff/ff/ff\x07", "\x1b]12;#ff8800\x07", "\x1b]11;#f80\x07",
		"\x1b]11;rgba:ffff/0000/0000/8000\x07", "\x1b]11;rgb:1/2/3\x07", "\x1b]11;notacolor\x07", "\x1b]11;\x07", "\x1b]11;rgb:8080/8080/8080\x07", "\x1b]11;rgb:7f7f/7f7f/7f7f\x07",
		"\x1b]52;c;aGk=\x07", "\x1b]52;p;aGVsbG8=\x1b\\", "\x1b]52\x1b\\", "\x1b]52;c;!\x1b\\", "\x1b]52;;aGk=\x07", "\x1b]52;c;\x07", "\x1b]52;s0;aGk=\x07",
		"\x1b]7501;?\x07", "\x1b]7501;?foo=1\x07", "\x1b]7501;state=idle\x07",
		"\x1b]0;title\x07", "\x1b]1337;foo\x1b\\", "\x1b]11;rgb:ffff/ffff/ffff\x9c", "\x9d11;rgb:0/0/0\x07", "\x1b]11;rgb\x18", "\x1b]11;rgb\x1a", "\x1b]11;rgb\x1bx",
		"\x1b_Gi=1;OK\x1b\\", "\x1b_Gi=31,p=7;ENOENT:file not found\x1b\\", "\x1b_Ga=q;\x1b\\", "\x1b_Xhello\x1b\\", "\x9f" + "Gi=1;OK\x1b\\",
		"\x1b^privacy\x1b\\", "\x1bXstring\x1b\\", "\x1bP?1;2:3+zABC\x1b\\", "\x1b[z", "\x1bOz", "\x1b[----X", "\x1b[?1;2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;23;24;25;26;27;28;29;30;31;32;33;34c",
	}
	g.writeCases("decode/replies.json", "TERM-083,TERM-084,TERM-053,TERM-054,TERM-085,TERM-086,TERM-087,TERM-088,TERM-089,TERM-090,TERM-091,TERM-092,TERM-093,TERM-094,TERM-095,TERM-096,TERM-097,TERM-098,TERM-100,TERM-046",
		"terminal replies: focus/blur, color-scheme DSR, CPR/DECXCPR (F3 ambiguity), DA1/DA2/DA3, XTVERSION, XTGETTCAP, DECRPM, window ops, OSC 10/11/12 colors, OSC 52, OSC 7501, OSC terminators/cancel, kitty graphics APC, PM/SOS, unknown sequences. Records two upstream crashes: the scanner panics on a CSI with more than 32 params, and String() panics on a BackgroundColor event with a nil colour",
		hdr("terminal replies"), casesFor(0, replies))

	// Win32 input mode.
	var win []string
	for _, w := range [][6]int{
		{65, 30, 97, 1, 0, 1}, {65, 30, 97, 0, 0, 1}, {65, 30, 65, 1, 16, 1}, {65, 30, 1, 1, 8, 1}, {65, 30, 97, 1, 2, 1},
		{13, 28, 13, 1, 0, 1}, {8, 14, 8, 1, 0, 1}, {9, 15, 9, 1, 0, 1}, {27, 1, 27, 1, 0, 1}, {32, 57, 32, 1, 0, 1},
		{38, 72, 0, 1, 0, 1}, {40, 80, 0, 1, 256, 1}, {37, 75, 0, 1, 8, 1}, {112, 59, 0, 1, 0, 1}, {123, 88, 0, 1, 0, 1},
		{46, 83, 0, 1, 0, 1}, {33, 73, 0, 1, 0, 1}, {16, 42, 0, 1, 16, 1}, {17, 29, 0, 1, 8, 1}, {18, 56, 0, 1, 2, 1},
		{0, 0, 233, 1, 0, 1}, {65, 30, 97, 1, 0, 3}, {96, 82, 48, 1, 32, 1}, {20, 58, 0, 1, 128, 1},
	} {
		win = append(win, fmt.Sprintf("\x1b[%d;%d;%d;%d;%d;%d_", w[0], w[1], w[2], w[3], w[4], w[5]))
	}
	win = append(win, "\x1b[65;30;97;1;0_", "\x1b[_", "\x1b[0;0;55357;1;0;1_\x1b[0;0;56832;1;0;1_")
	g.writeCases("decode/win32_input.json", "TERM-099",
		"win32-input-mode CSI Vk;Sc;Uc;Kd;Cs;Rc _ key events (press/release, control-key state modifiers, repeat count, surrogate pairs)",
		hdr("win32 input mode"), casesFor(0, win))

	// Concatenated and split input.
	multi := []string{
		"abc\x1b[A\x1b[<0;1;1M\x1b[Ixyz",
		"\x1b[z\x1bOz\x1bO2 \x1bP?1;2:3+zABC\x1b\\",
		"\x1b]52\x1b\\\x1b]52;c;!\x1b\\\x1b]52;c;aGk=\x1b\\",
		"\x1b]7501;?\x07\x1b]7501;?\x1b\\\x1b]7501;?foo=1\x07",
		"\x1b[@\x1b[^\x1b[~",
		"a\x1b",
		"\x1b[A\x1b[",
		"\x1b[1;5",
		"\x1b]11;rgb:0000/0000",
		"\x1bP>|kitty",
		"\x1b_Gi=1",
		"\x1b[<0;1;1",
		"\x1b[M ",
		"\x1bO",
		"\x1b[",
		"\x1b]",
		"\x1bP",
		"\x1b_",
		"\x1b^",
		"\x1bX",
		"\x1b\x1b[",
	}
	g.writeCases("decode/sequences_and_partials.json", "TERM-021,TERM-035,TERM-047,TERM-086,TERM-034",
		"concatenated sequences and incomplete sequences: what the scanner emits before the escape timeout and after it expires",
		hdr("concatenated and partial input"), casesFor(0, multi))
}
