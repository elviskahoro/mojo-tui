package main

import (
	"bytes"
	"fmt"
	"io"

	"github.com/spf13/pflag"
)

// opRow is one API call of an error scenario.
type opRow struct {
	Op     string   `json:"op"`
	Args   []string `json:"args"`
	Result any      `json:"result,omitempty"`
	Error  *ErrInfo `json:"error,omitempty"`
	Panic  *string  `json:"panic,omitempty"` // upstream panics; the port raises with this text
	Output string   `json:"output"`          // bytes written to Output() by this call
}

type opRunner struct {
	fs   *pflag.FlagSet
	buf  *bytes.Buffer
	rows []opRow
}

func newOps(name string) *opRunner {
	r := &opRunner{fs: pflag.NewFlagSet(name, pflag.ContinueOnError), buf: &bytes.Buffer{}}
	r.fs.SetOutput(r.buf)
	return r
}

func (r *opRunner) do(op string, args []string, fn func() (any, error)) {
	r.buf.Reset()
	row := opRow{Op: op, Args: args}
	func() {
		defer func() {
			if p := recover(); p != nil {
				row.Panic = s(fmt.Sprint(p))
			}
		}()
		res, err := fn()
		row.Result = res
		row.Error = errInfo(err)
	}()
	row.Output = r.buf.String()
	if row.Args == nil {
		row.Args = []string{}
	}
	r.rows = append(r.rows, row)
}

func (r *opRunner) define(fd FlagDef) {
	r.do("define", []string{fd.Kind, fd.Name, fd.Short}, func() (any, error) {
		defineFlag(r.fs, fd, &callbackLog{})
		return nil, nil
	})
}

func (r *opRunner) state() []FlagState {
	var out []FlagState
	r.fs.VisitAll(func(f *pflag.Flag) {
		st, _ := flagState(r.fs, f)
		out = append(out, st)
	})
	if out == nil {
		out = []FlagState{}
	}
	return out
}

func lookupName(f *pflag.Flag) any {
	if f == nil {
		return nil
	}
	return f.Name
}

func genErrors(e *emitter) {
	emit := func(name string, r *opRunner, reqs []string, desc string) {
		e.json("errors/"+name+".json", map[string]any{"set_name": r.fs.Name(), "ops": r.rows, "final_flags": r.state()}, reqs, desc)
	}

	r := newOps("defs")
	r.define(F("int", "num", "n"))
	r.define(F("string", "num", ""))
	emit("redefined_flag", r, []string{"FLG-023", "FLG-283"}, "redefinition: '<set> flag redefined: <name>' + newline to output")

	r = newOps("defs")
	r.do("set_normalize_func", []string{"word_sep_dot"}, func() (any, error) { r.fs.SetNormalizeFunc(normalizerFor("word_sep_dot")); return nil, nil })
	r.define(F("bool", "my-flag", ""))
	r.define(F("bool", "my_flag", ""))
	emit("redefined_normalized", r, []string{"FLG-023", "FLG-021"}, "redefinition through the normalizer names the flag as given")

	r = newOps("defs")
	r.define(F("bool", "flag", "ab"))
	emit("shorthand_too_long", r, []string{"FLG-024", "FLG-026", "DEVIATION"}, "shorthand 'ab': message without newline; upstream keeps the long name registered (FLG-026 Deviation)")

	r = newOps("defs")
	r.define(F("bool", "flag", "é"))
	emit("shorthand_multibyte", r, []string{"FLG-024", "FLG-026", "DEVIATION"}, "a 2-byte shorthand is more than one ASCII character; upstream keeps the long name (FLG-026 Deviation)")

	r = newOps("my set")
	r.define(F("bool", "first", "x"))
	r.define(F("int", "second", "x"))
	emit("shorthand_collision", r, []string{"FLG-025", "FLG-026", "DEVIATION"}, "shorthand collision message; upstream keeps the long name (FLG-026 Deviation)")

	r = newOps("")
	r.define(F("bool", "first", "'"))
	r.define(F("int", "second", "'"))
	emit("shorthand_collision_quote", r, []string{"FLG-025", "FLG-146", "FLG-026", "DEVIATION"}, "shorthand collision on ' with an empty set name (Go %q of a byte)")

	r = newOps("x")
	for _, fd := range []FlagDef{F("bool", "", ""), F("bool", "=eq", ""), F("bool", "-dash", ""), F("bool", "sp ace", "")} {
		r.define(fd)
	}
	r.do("parse", []string{"--=eq"}, func() (any, error) { return nil, r.fs.Parse([]string{"--=eq"}) })
	r.do("lookup", []string{""}, func() (any, error) { return lookupName(r.fs.Lookup("")), nil })
	r.do("lookup", []string{"sp ace"}, func() (any, error) { return lookupName(r.fs.Lookup("sp ace")), nil })
	emit("long_names_not_validated", r, []string{"FLG-028"}, "any long name is accepted, including empty and =eq")

	r = newOps("lk")
	r.define(F("bool", "boola", "a"))
	r.do("shorthand_lookup", []string{"a"}, func() (any, error) { return lookupName(r.fs.ShorthandLookup("a")), nil })
	r.do("shorthand_lookup", []string{""}, func() (any, error) { return lookupName(r.fs.ShorthandLookup("")), nil })
	r.do("shorthand_lookup", []string{"z"}, func() (any, error) { return lookupName(r.fs.ShorthandLookup("z")), nil })
	r.do("shorthand_lookup", []string{"ab"}, func() (any, error) { return lookupName(r.fs.ShorthandLookup("ab")), nil })
	r.do("shorthand_lookup", []string{"é"}, func() (any, error) { return lookupName(r.fs.ShorthandLookup("é")), nil })
	r.do("lookup", []string{"boola"}, func() (any, error) { return lookupName(r.fs.Lookup("boola")), nil })
	r.do("lookup", []string{"nope"}, func() (any, error) { return lookupName(r.fs.Lookup("nope")), nil })
	emit("shorthand_lookup", r, []string{"FLG-040", "FLG-041"}, "TestShorthandLookup and the multi-byte panic text")

	r = newOps("marks")
	r.define(F("bool", "flag", "f"))
	r.do("set", []string{"nope", "1"}, func() (any, error) { return nil, r.fs.Set("nope", "1") })
	r.do("set", []string{"flag", "maybe"}, func() (any, error) { return nil, r.fs.Set("flag", "maybe") })
	r.do("set", []string{"flag", "true"}, func() (any, error) { return nil, r.fs.Set("flag", "true") })
	r.do("set_annotation", []string{"nope", "k"}, func() (any, error) { return nil, r.fs.SetAnnotation("nope", "k", []string{"v"}) })
	r.do("set_annotation", []string{"flag", "k", "v1", "v2"}, func() (any, error) { return nil, r.fs.SetAnnotation("flag", "k", []string{"v1", "v2"}) })
	r.do("set_annotation", []string{"flag", "k", "v3"}, func() (any, error) { return nil, r.fs.SetAnnotation("flag", "k", []string{"v3"}) })
	r.do("set_annotation", []string{"flag", "empty"}, func() (any, error) { return nil, r.fs.SetAnnotation("flag", "empty", []string{}) })
	r.do("mark_deprecated", []string{"nope", "m"}, func() (any, error) { return nil, r.fs.MarkDeprecated("nope", "m") })
	r.do("mark_deprecated", []string{"flag", ""}, func() (any, error) { return nil, r.fs.MarkDeprecated("flag", "") })
	r.do("mark_shorthand_deprecated", []string{"nope", "m"}, func() (any, error) { return nil, r.fs.MarkShorthandDeprecated("nope", "m") })
	r.do("mark_shorthand_deprecated", []string{"flag", ""}, func() (any, error) { return nil, r.fs.MarkShorthandDeprecated("flag", "") })
	r.do("mark_hidden", []string{"nope"}, func() (any, error) { return nil, r.fs.MarkHidden("nope") })
	r.do("mark_shorthand_deprecated", []string{"flag", "use --flag"}, func() (any, error) { return nil, r.fs.MarkShorthandDeprecated("flag", "use --flag") })
	r.do("mark_deprecated", []string{"flag", "gone"}, func() (any, error) { return nil, r.fs.MarkDeprecated("flag", "gone") })
	r.do("changed", []string{"flag"}, func() (any, error) { return r.fs.Changed("flag"), nil })
	r.do("changed", []string{"nope"}, func() (any, error) { return r.fs.Changed("nope"), nil })
	r.do("n_flag", nil, func() (any, error) { return r.fs.NFlag(), nil })
	r.do("has_flags", nil, func() (any, error) { return r.fs.HasFlags(), nil })
	r.do("has_available_flags", nil, func() (any, error) { return r.fs.HasAvailableFlags(), nil })
	emit("set_and_mark", r, []string{"FLG-042", "FLG-043", "FLG-044", "FLG-046", "FLG-047", "FLG-049", "FLG-050", "FLG-051", "FLG-052", "FLG-007", "FLG-140"},
		"Set / SetAnnotation / Mark* error texts and their effects")

	r = newOps("args")
	r.define(F("bool", "b", ""))
	r.do("parse", []string{"x", "--b", "y"}, func() (any, error) { return nil, r.fs.Parse([]string{"x", "--b", "y"}) })
	for _, i := range []int{-1, 0, 1, 2} {
		r.do("arg", []string{fmt.Sprint(i)}, func() (any, error) { return r.fs.Arg(i), nil })
	}
	r.do("n_arg", nil, func() (any, error) { return r.fs.NArg(), nil })
	r.do("args_len_at_dash", nil, func() (any, error) { return r.fs.ArgsLenAtDash(), nil })
	r.do("parsed", nil, func() (any, error) { return r.fs.Parsed(), nil })
	r.do("name", nil, func() (any, error) { return r.fs.Name(), nil })
	emit("args_accessors", r, []string{"FLG-048", "FLG-004", "FLG-009", "FLG-054"}, "Arg(i) bounds, NArg, ArgsLenAtDash, Parsed, Name")

	// Getters: undefined names and type mismatches for every kind (FLG-230, FLG-233, FLG-192).
	r = newOps("getters")
	r.define(F("duration", "dur", ""))
	r.define(F("count", "cnt", ""))
	r.define(F("int", "num", ""))
	r.define(F("func", "fn", ""))
	for _, k := range kindOrder {
		ki := kinds[k]
		if ki.get == nil {
			continue
		}
		k := k
		r.do("get_"+k, []string{"missing"}, func() (any, error) { v, err := ki.get(r.fs, "missing"); return encOrNil(v, err), err })
		target := "dur"
		if k == "duration" {
			target = "num"
		}
		r.do("get_"+k, []string{target}, func() (any, error) { v, err := ki.get(r.fs, target); return encOrNil(v, err), err })
	}
	r.do("get_int", []string{"cnt"}, func() (any, error) { v, err := r.fs.GetInt("cnt"); return encOrNil(v, err), err })
	r.do("get_string", []string{"fn"}, func() (any, error) { v, err := r.fs.GetString("fn"); return encOrNil(v, err), err })
	emit("getters", r, []string{"FLG-230", "FLG-233", "FLG-192", "FLG-235", "FLG-143"}, "every typed getter on a missing flag and on a flag of another type")

	// AddFlagSet merge, skip and shorthand collision (FLG-073, FLG-074).
	{
		r := newOps("child")
		parent := pflag.NewFlagSet("parent", pflag.ContinueOnError)
		parent.SetOutput(io.Discard)
		parent.BoolP("verbose", "v", false, "parent verbose")
		parent.String("shared", "parent", "parent shared")
		parent.IntP("vee", "x", 0, "collides with child -x")
		parent.Bool("zzz", false, "after the collision in visit order")
		r.define(F("string", "shared", "").def("child"))
		r.define(F("bool", "xray", "x"))
		r.do("add_flag_set", []string{"parent"}, func() (any, error) { r.fs.AddFlagSet(parent); return nil, nil })
		r.do("add_flag_set", []string{"nil"}, func() (any, error) { r.fs.AddFlagSet(nil); return nil, nil })
		emit("add_flag_set_collision", r, []string{"FLG-073", "FLG-074", "FLG-025", "FLG-026", "DEVIATION"},
			"AddFlagSet: existing long names skipped silently, shorthand collision panics, flags added before it stay; upstream also keeps the colliding flag (FLG-026 Deviation) (parent: verbose/-v, shared, vee/-x, zzz)")
	}
}

func encOrNil(v any, err error) any {
	if err != nil {
		return nil
	}
	return encodeNative(v)
}
