package main

import (
	"fmt"
	"reflect"
	"strings"
	"unsafe"

	uv "github.com/charmbracelet/ultraviolet"
)

// The input scanner (key lookup table + bracketed-paste accumulation) is
// unexported upstream and only reachable through TerminalReader.StreamEvents,
// which is timer driven. To keep goldens deterministic and to observe the
// "wait for more bytes" state (expired=false) we call the upstream functions
// directly via go:linkname. No upstream logic is reimplemented here.

// buildKeysTable is ultraviolet's lookup-table builder (key_table.go).
//
//go:linkname buildKeysTable github.com/charmbracelet/ultraviolet.buildKeysTable
func buildKeysTable(flags uv.LegacyKeyEncoding, term string, useTerminfo bool) map[string]uv.Key

// scanEvents is (*eventScanner).scanEvents (terminal_reader.go).
//
//go:linkname scanEvents github.com/charmbracelet/ultraviolet.(*eventScanner).scanEvents
func scanEvents(s unsafe.Pointer, buf []byte, expired bool) (int, []uv.Event)

// scanner wraps the eventScanner of a fresh TerminalReader.
type scanner struct {
	p unsafe.Pointer
}

const scanTerm = "xterm-256color"

// newScanner returns the upstream eventScanner configured exactly as
// NewTerminalReader does, but with the given legacy flags applied to both
// the decoder and the lookup table (upstream builds the table from
// TerminalReader.Legacy).
func newScanner(flags uv.LegacyKeyEncoding) *scanner {
	tr := uv.NewTerminalReader(strings.NewReader(""), scanTerm)
	f := reflect.ValueOf(tr).Elem().FieldByName("eventScanner")
	p := f.UnsafePointer()
	sv := reflect.NewAt(f.Type().Elem(), p).Elem()
	setField(sv, "EventDecoder", reflect.ValueOf(uv.EventDecoder{Legacy: flags}))
	setField(sv, "table", reflect.ValueOf(buildKeysTable(flags, scanTerm, false)))
	return &scanner{p: p}
}

func setField(sv reflect.Value, name string, v reflect.Value) {
	f := sv.FieldByName(name)
	reflect.NewAt(f.Type(), unsafe.Pointer(f.UnsafeAddr())).Elem().Set(v)
}

// scan calls the upstream scanner. An upstream panic is returned as
// panicked != "" (with n = 0 and no events) so the golden can record it.
func (s *scanner) scan(buf []byte, expired bool) (n int, evs []uv.Event) {
	n, evs, _ = s.scanSafe(buf, expired)
	return n, evs
}

func (s *scanner) scanSafe(buf []byte, expired bool) (n int, evs []uv.Event, panicked string) {
	defer func() {
		if r := recover(); r != nil {
			n, evs, panicked = 0, nil, fmt.Sprint(r)
		}
	}()
	n, evs = scanEvents(s.p, buf, expired)
	return n, evs, ""
}
