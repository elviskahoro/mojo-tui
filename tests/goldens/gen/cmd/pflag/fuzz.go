package main

import (
	"fmt"
	"math/rand"
)

// Differential fuzz set (§5.1 step 5): random argument vectors over a fixed
// 12-flag set, fixed seeds. Inputs and outputs are stored.

func fuzzFlags() []FlagDef {
	return []FlagDef{
		F("bool", "alpha", "a"),
		F("bool", "beta", "b"),
		F("int", "num", "n"),
		F("string", "name", ""),
		F("count", "verbose", "v"),
		F("string", "opt", "o").noopt("dflt"),
		F("stringSlice", "list", "s"),
		F("duration", "dur", "d"),
		F("float64", "ratio", "r"),
		F("int", "level", "x").noopt("9"),
		F("tristate", "tri", "t"),
		F("bool", "old", "q").depr("use --alpha").shdepr("use -a"),
	}
}

var specAlphabet = []string{"--", "-", "", "-a", "-ab", "-n5", "-n", "-n=", "--name", "--name=", "--name=v", "--unknown", "-u", "-h", "--help", "value", "-1", "---x"}
var extAlphabet = []string{"--", "-", "", "-a", "-ab", "-n5", "-n", "-n=", "--name", "--name=v", "--unknown", "--unknown=1", "-u", "-uk",
	"-h", "value", "-1", "-v", "-vv", "-vab", "-o", "-ox", "-x", "-x3", "-t", "-q", "--old", "-s", "a,b", "--list=c", "-d", "1s", "-r", "1e3", "--tri=maybe", "x"}

type fuzzRow struct {
	Args          []string          `json:"argv"`
	Error         *string           `json:"error"`
	Kind          string            `json:"error_kind,omitempty"`
	Positionals   []string          `json:"args"`
	ArgsLenAtDash int               `json:"args_len_at_dash"`
	Changed       map[string]string `json:"changed"` // name -> Value.String() for changed flags
	Output        string            `json:"output"`
}

func fuzzRun(set SetDef, argv []string) fuzzRow {
	c := &Case{Set: set, Flags: fuzzFlags(), Args: argv}
	res, dev := runCase(c)
	if dev {
		panic("fuzz uses no multi-key maps")
	}
	row := fuzzRow{Args: argv, Positionals: res.Args, ArgsLenAtDash: res.ArgsLenAtDash, Changed: map[string]string{}, Output: res.Output}
	if res.Error != nil {
		row.Error = &res.Error.Message
		row.Kind = res.Error.Kind
	}
	for _, f := range res.Flags {
		if f.Changed {
			row.Changed[f.Name] = f.Value
		}
	}
	return row
}

func genFuzz(e *emitter) {
	e.json("fuzz/flagset.json", map[string]any{"flags": fuzzFlags(), "spec_alphabet": specAlphabet, "ext_alphabet": extAlphabet,
		"note": "every fuzz_*.json file records its set config; each row is parsed on a fresh set"},
		[]string{"FLG-080", "FLG-100"}, "the 12-flag set and token alphabets used by fuzz/*.json")
	type batch struct {
		name     string
		seed     int64
		n        int
		alphabet []string
		set      SetDef
	}
	pass := defaultSet()
	pass.UnknownFlags = "pass"
	ign := defaultSet()
	ign.UnknownFlags = "ignore"
	ni := defaultSet()
	ni.Interspersed = false
	passNi := pass
	passNi.Interspersed = false
	batches := []batch{
		{"spec", 1, 2000, specAlphabet, defaultSet()},
		{"ext_error", 2, 500, extAlphabet, defaultSet()},
		{"ext_ignore", 3, 500, extAlphabet, ign},
		{"ext_pass", 4, 500, extAlphabet, pass},
		{"ext_nointerspersed", 5, 300, extAlphabet, ni},
		{"ext_pass_nointerspersed", 6, 300, extAlphabet, passNi},
	}
	const per = 250
	for _, b := range batches {
		rng := rand.New(rand.NewSource(b.seed))
		var rows []fuzzRow
		for i := 0; i < b.n; i++ {
			n := 1 + rng.Intn(6)
			argv := make([]string, n)
			for j := range argv {
				argv[j] = b.alphabet[rng.Intn(len(b.alphabet))]
			}
			rows = append(rows, fuzzRun(b.set, argv))
		}
		for k := 0; k*per < len(rows); k++ {
			end := min((k+1)*per, len(rows))
			e.json(fmt.Sprintf("fuzz/%s_%02d.json", b.name, k), map[string]any{"set": b.set, "seed": b.seed, "rows": rows[k*per : end]},
				[]string{"FLG-080", "FLG-081", "FLG-084", "FLG-090", "FLG-095", "FLG-100", "FLG-103", "FLG-108", "FLG-120"},
				fmt.Sprintf("differential fuzz rows %d..%d (%s alphabet, unknown=%s, interspersed=%v)", k*per, end-1, b.name, b.set.UnknownFlags, b.set.Interspersed))
		}
	}
}
