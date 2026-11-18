// Command goldens generates width reference data for the tui W0.3 spike
// (decision D5) from the pinned upstream stack:
//
//	github.com/charmbracelet/x/ansi      v0.11.9
//	github.com/clipperhouse/displaywidth v0.11.0
//	github.com/clipperhouse/uax29/v2     v2.7.0
//	github.com/mattn/go-runewidth        v0.0.27
//
// Modes:
//
//	goldens corpus CORPUS_TSV OUT_TSV
//	  Reads the corpus (label \t hex codepoints per line) and writes
//	  label \t grapheme-width \t wc-width per entry, where the widths are
//	  ansi.StringWidth / ansi.StringWidthWc.
//
//	goldens dump OUT_TSV
//	  Whole-codepoint classification: for every rune except surrogates,
//	  prints a line "hex \t displaywidth-rune \t ansi-wc-rune" whenever the
//	  pair changes from the previous codepoint (run-length style). The
//	  first line is always emitted. Consecutive lines therefore define
//	  half-open ranges [prev+1, next].
package main

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"

	"github.com/charmbracelet/x/ansi"
	"github.com/clipperhouse/displaywidth"
)

func fatal(format string, args ...any) {
	fmt.Fprintf(os.Stderr, format+"\n", args...)
	os.Exit(1)
}

func parseCorpusLine(line string) (label string, s string) {
	tab := strings.IndexByte(line, '\t')
	if tab < 0 {
		fatal("corpus line missing tab: %q", line)
	}
	label = line[:tab]
	rest := strings.TrimSpace(line[tab+1:])
	if rest == "" {
		return label, ""
	}
	var sb strings.Builder
	for _, tok := range strings.Fields(rest) {
		v, err := strconv.ParseUint(tok, 16, 32)
		if err != nil {
			fatal("bad codepoint token %q in line %q: %v", tok, label, err)
		}
		sb.WriteRune(rune(v))
	}
	return label, sb.String()
}

func runCorpus(corpusPath, outPath string) {
	in, err := os.Open(corpusPath)
	if err != nil {
		fatal("open corpus: %v", err)
	}
	defer in.Close()

	out, err := os.Create(outPath)
	if err != nil {
		fatal("create out: %v", err)
	}
	defer out.Close()

	w := bufio.NewWriter(out)
	scanner := bufio.NewScanner(in)
	scanner.Buffer(make([]byte, 1024*1024), 1024*1024)
	for scanner.Scan() {
		line := scanner.Text()
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		label, s := parseCorpusLine(line)
		fmt.Fprintf(w, "%s\t%d\t%d\n", label, ansi.StringWidth(s), ansi.StringWidthWc(s))
	}
	if err := scanner.Err(); err != nil {
		fatal("read corpus: %v", err)
	}
	if err := w.Flush(); err != nil {
		fatal("flush: %v", err)
	}
}

func runDump(outPath string) {
	out, err := os.Create(outPath)
	if err != nil {
		fatal("create out: %v", err)
	}
	defer out.Close()
	w := bufio.NewWriter(out)
	options := displaywidth.Options{}
	prevDW, prevWC := -1, -1
	for r := rune(0); r <= 0x10FFFF; r++ {
		if r >= 0xD800 && r <= 0xDFFF {
			continue
		}
		dw := options.Rune(r)
		s := string(r)
		wc := ansi.StringWidthWc(s)
		if dw != prevDW || wc != prevWC {
			fmt.Fprintf(w, "%X\t%d\t%d\n", r, dw, wc)
			prevDW, prevWC = dw, wc
		}
	}
	if err := w.Flush(); err != nil {
		fatal("flush: %v", err)
	}
}

func main() {
	if len(os.Args) < 2 {
		fatal("usage: goldens corpus CORPUS_TSV OUT_TSV | goldens dump OUT_TSV")
	}
	switch os.Args[1] {
	case "corpus":
		if len(os.Args) != 4 {
			fatal("usage: goldens corpus CORPUS_TSV OUT_TSV")
		}
		runCorpus(os.Args[2], os.Args[3])
	case "dump":
		if len(os.Args) != 3 {
			fatal("usage: goldens dump OUT_TSV")
		}
		runDump(os.Args[2])
	default:
		fatal("unknown mode %q", os.Args[1])
	}
}
