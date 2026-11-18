package main

import (
	"strings"

	uv "github.com/charmbracelet/ultraviolet"
)

const scanFormat = "Each case feeds chunks into one upstream event scanner, mirroring TerminalReader.StreamEvents: " +
	"every op appends to (feed) or flushes (timeout = escape timeout fired, eof = reader closed) the pending buffer, " +
	"then scans it with expired=false (feed) or expired=true (timeout/eof). Each step records the bytes consumed, " +
	"the events emitted, and the bytes still buffered afterwards."

// scanOp is one input action: a chunk of bytes, or a timeout/EOF flush.
type scanOp struct {
	feed  string
	flush string // "timeout" or "eof"
}

func feed(s string) scanOp { return scanOp{feed: s} }

var timeout = scanOp{flush: "timeout"}
var eof = scanOp{flush: "eof"}

func runScan(name string, flags uv.LegacyKeyEncoding, ops ...scanOp) obj {
	sc := newScanner(flags)
	var buf []byte
	steps := []obj{}
	var all []uv.Event
	for _, op := range ops {
		st := obj{}
		expired := false
		if op.flush != "" {
			st["op"] = op.flush
			expired = true
		} else {
			st["op"] = "feed"
			st["bytes"] = bytesJSON([]byte(op.feed))
			buf = append(buf, op.feed...)
		}
		n, evs, panicked := 0, []uv.Event(nil), ""
		if len(buf) > 0 {
			n, evs, panicked = sc.scanSafe(buf, expired)
		}
		if panicked != "" {
			st["panic"] = panicked
		}
		if n > len(buf) {
			// Upstream reported consuming more bytes than it was given.
			st["n_exceeds_buffer"] = len(buf)
			n = len(buf)
		}
		st["n"] = n
		buf = buf[n:]
		st["events"] = eventsJSON(evs)
		st["buffered"] = bytesJSON(buf)
		steps = append(steps, st)
		all = append(all, evs...)
	}
	return obj{"name": name, "steps": steps, "all_events": eventsJSON(all)}
}

func genScan(g *generator) {
	hdr := func(title string) obj { return obj{"title": title, "format": scanFormat} }

	paste := []obj{
		runScan("basic", 0, feed("\x1b[200~hello\x1b[201~"), eof),
		runScan("empty", 0, feed("\x1b[200~\x1b[201~"), eof),
		runScan("controls and newlines", 0, feed("\x1b[200~a\r\nb\tc\x7fd\x00e\x1b[201~"), eof),
		runScan("escape sequences inside keep raw bytes", 0, feed("\x1b[200~a\x1b[Ab\x1bOPc\x1b[1;5Cd\x1b[201~"), eof),
		runScan("mouse and focus inside are discarded", 0, feed("\x1b[200~a\x1b[<0;1;1Mb\x1b[Ic\x1b]11;rgb:0/0/0\x07d\x1b[201~"), eof),
		runScan("unicode and emoji", 0, feed("\x1b[200~héllo 世界 👨\u200d👩\u200d👧 🇯🇵\x1b[201~"), eof),
		runScan("invalid utf8 dropped", 0, feed("\x1b[200~a\xffb\xc3c\x1b[201~"), eof),
		runScan("text before and after", 0, feed("x\x1b[200~mid\x1b[201~y"), eof),
		runScan("split across reads", 0, feed("\x1b[200~hel"), feed("lo\x1b[2"), feed("01~"), eof),
		runScan("start marker split", 0, feed("\x1b[20"), feed("0~abc"), feed("\x1b[201~"), eof),
		runScan("lone ESC at chunk end waits", 0, feed("\x1b[200~a\x1b"), feed("b\x1b[201~"), eof),
		runScan("lone ESC inside paste then timeout", 0, feed("\x1b[200~a\x1b"), timeout, feed("b\x1b[201~"), eof),
		runScan("partial CSI inside paste then timeout", 0, feed("\x1b[200~a\x1b[1;"), timeout, feed("b\x1b[201~"), eof),
		runScan("unterminated paste then eof", 0, feed("\x1b[200~abc"), eof),
		runScan("nested start resets buffer", 0, feed("\x1b[200~abc\x1b[200~def\x1b[201~"), eof),
		runScan("end without start", 0, feed("\x1b[201~a"), eof),
		runScan("two pastes", 0, feed("\x1b[200~one\x1b[201~\x1b[200~two\x1b[201~"), eof),
		runScan("win32 keys inside paste", 0, feed("\x1b[200~\x1b[65;30;97;1;0;1_\x1b[13;28;13;1;0;1_\x1b[9;15;9;1;0;1_\x1b[201~"), eof),
	}
	g.writeCases("scan/bracketed_paste.json", "TERM-078,TERM-079,TERM-080,TERM-081",
		"bracketed paste accumulation in the scanner: text, controls, escape sequences, discarded events, invalid UTF-8, split reads, timeouts",
		hdr("bracketed paste"), paste)

	split := []obj{
		runScan("ESC then [A", 0, feed("\x1b"), feed("[A"), eof),
		runScan("ESC then timeout then [A", 0, feed("\x1b"), timeout, feed("[A"), eof),
		runScan("CSI split mid-params", 0, feed("\x1b[1;"), feed("5A"), eof),
		runScan("CSI prefix then timeout", 0, feed("\x1b["), timeout, eof),
		runScan("CSI partial then timeout", 0, feed("\x1b[1;5"), timeout, eof),
		runScan("SS3 prefix then timeout", 0, feed("\x1bO"), timeout, eof),
		runScan("OSC split", 0, feed("\x1b]11;rgb:0000/"), feed("0000/0000\x07"), eof),
		runScan("OSC unterminated then timeout", 0, feed("\x1b]11;rgb:0000/0000"), timeout, eof),
		runScan("DCS split at ST", 0, feed("\x1bP>|kitty(0.36)\x1b"), feed("\\"), eof),
		runScan("SGR mouse split", 0, feed("\x1b[<0;1"), feed("0;5M"), eof),
		runScan("X10 mouse split", 0, feed("\x1b[M"), feed(" *%"), eof),
		runScan("text then ESC then letter", 0, feed("ab\x1b"), feed("c"), eof),
		runScan("ESC ESC split", 0, feed("\x1b"), feed("\x1b"), eof),
		runScan("ESC [ then timeout is alt+[", 0, feed("\x1b["), timeout),
		runScan("ESC O then timeout is alt+shift+o", 0, feed("\x1bO"), timeout),
		runScan("ESC P then timeout", 0, feed("\x1bP"), timeout),
		runScan("ESC ] then timeout", 0, feed("\x1b]"), timeout),
		runScan("ESC _ then timeout", 0, feed("\x1b_"), timeout),
		runScan("UTF-8 split", 0, feed("\xe2\x98"), feed("\x83"), eof),
		runScan("grapheme split across reads", 0, feed("👨\u200d"), feed("👩"), eof),
		runScan("many keys one read", 0, feed("hello\x1b[A\x1b[B\r"), eof),
		runScan("lookup table whole buffer", 0, feed("\x1b[1;5A"), eof),
		runScan("lookup table after expiry", 0, feed("\x1b[1;5"), timeout),
		runScan("win32 surrogate pair split", 0, feed("\x1b[0;0;55357;1;0;1_"), feed("\x1b[0;0;56832;1;0;1_"), eof),
	}
	g.writeCases("scan/split_reads.json", "TERM-020,TERM-021,TERM-026,TERM-035,TERM-047,TERM-057,TERM-086",
		"split reads and escape-timeout expiry: incomplete sequences are held until more bytes arrive or the timeout fires. n_exceeds_buffer marks an upstream step that reported consuming more bytes than it was given (win32 surrogate pair)",
		hdr("split reads and timeouts"), split)

	// Long input: count only, plus the first and last events.
	long := strings.Repeat("a", 5000) + "\x1b[A" + strings.Repeat("é", 3000)
	sc := newScanner(0)
	n, evs := sc.scan([]byte(long), false)
	g.writeJSON("scan/long_input.json", obj{
		"input":        "5000 x 'a', then ESC [ A, then 3000 x U+00E9",
		"input_length": len(long),
		"n":            n,
		"event_count":  len(evs),
		"first":        eventJSON(evs[0]),
		"middle":       eventJSON(evs[5000]),
		"last":         eventJSON(evs[len(evs)-1]),
	}, "TERM-013,TERM-020", "long input in one scan (larger than the 4096-byte read buffer): every byte consumed, one event per key")
}
