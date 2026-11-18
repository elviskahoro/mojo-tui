package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"runtime/debug"
	"strings"
)

// genFixtures documents the JSON formats used by the goldens.
func genFixtures(e *emitter) {
	e.json("fixtures/format.json", map[string]any{
		"upstream": "github.com/spf13/pflag d77ebfaebd65f3d860d1351b6b4b01827e54e8e5 (generated with Go stdlib behaviour of the generator's Go version; time.Local forced to UTC)",
		"parse_case_files": "parse/**, deviations/*: {input: Case, result: Result}. Build a FlagSet from input.set, define input.flags in order " +
			"(install the normalizer after set.normalizer_after flags), apply input.set_calls with FlagSet.Set, run every input.pre_parses entry with Parse, " +
			"then Parse(input.args) (or ParseAll when mode=parse_all), with SetOutput(buffer) and ContinueOnError.",
		"Case.set": "name; sort_flags; interspersed; unknown_flags: error | ignore (UnknownFlagsHandling=IgnoreUnknownFlag) | ignore_bool (deprecated UnknownFlags=true) | pass; normalizer: identity | word_sep_dot | alias_old_valid | alias_dir_src",
		"normalizers": map[string]string{
			"identity":        "name unchanged",
			"word_sep_dot":    "replace every '-' and '_' with '.'",
			"alias_old_valid": "word_sep_dot, then 'old.valid.flag' becomes 'valid.flag'",
			"alias_dir_src":   "'dir' becomes 'src', anything else unchanged",
		},
		"Case.flags[].default": "text applied with Value.Set on a temporary value of the kind; the native result is the definer's default. " +
			"Absent = Go zero value (nil slices/maps/IP). For collection kinds (…Slice, stringArray, stringTo…) an empty text means an empty collection. Kind count takes no default.",
		"Case.flags[].no_opt_def_val": "when present, overwrites Flag.NoOptDefVal after definition (absent = definer's own: bool/boolfunc/custom bool-like \"true\", count \"+1\")",
		"Case.flags[].formats":        "time layouts (absent = RFC3339Nano, RFC1123Z)",
		"callbacks": "func/boolfunc flags record [flag name, value] for every call in result.callbacks and return the error 'callback rejected bad' when value == 'bad'. " +
			"In parse_all mode the parse_all callback records [flag name, value] instead and returns 'callback rejected <v>' when v == parse_all_fail_on.",
		"Result": "error: null or {message, go_type, kind, is_usage_error, accessor values}; output: bytes written to Output(); args; n_arg; args_len_at_dash; n_flag; " +
			"visit_all_order and visit_order (VisitAll / Visit names); flags[] in VisitAll order with value (Value.String()), def_value, no_opt_def_val, changed, hidden, " +
			"deprecated, shorthand_deprecated, getter {value | error}; flag_usages = FlagUsagesWrapped(0); usages_wrapped[width] when recorded.",
		"error.kind": "HELP | NOT_EXIST | NO_SUCH_FLAG | UNKNOWN_FLAG | UNKNOWN_SHORTHAND | VALUE_REQUIRED | INVALID_VALUE | INVALID_SYNTAX | CALLBACK | OTHER (FLG-144, FLG-147)",
		"getter values": "every number is a decimal string (floats: strconv 'g' -1 at the kind's bit size); durations are nanoseconds; IP/IPMask/IPNet via String(); " +
			"bytes as lowercase hex; time as RFC3339Nano (\"\" for zero); slices as lists; maps as objects.",
		"stringToInt":  "Value.String()/value of stringToInt(64) with more than one key is written with keys sorted (FLG-225 fixed form; upstream order is random). Files containing one are tagged DEVIATION.",
		"usage files":  "usage/<name>.input.json holds the Case (flags parsed with input.args first) and usage/<name>.w<W>.golden is FlagUsagesWrapped(W), raw bytes.",
		"errors files": "errors/*.json: ops[] of API calls in order with result, error, panic text (port raises) and bytes written to Output() by that call; final_flags after all ops.",
		"values files": "values/<kind>.json: defaults[] (DefValue, usage line, getter per default text; null = Go zero), sequential_value_set[] (Value.Set calls on one value whose default is the kind's table default), " +
			"fresh_value_set[] (each input on a fresh zero-default value), slice_ops[] (SliceValue Append/Replace/GetSlice and later Set).",
		"fuzz files":     "fuzz/*.json: rows parsed on a fresh fuzz/flagset.json set with the file's set config; changed maps flag name to Value.String().",
		"process files":  "process/*.json: child process runs with ExitOnError / PanicOnError / global CommandLine; panics keep stderr up to the 'panic: ' line.",
		"gocompat files": "gocompat/*.json: Go stdlib tables for the shared Go-compatibility module; *_hex fields carry exact bytes where text may be invalid UTF-8.",
	}, []string{"-"}, "description of every JSON format in this directory")
	e.json("fixtures/custom_kinds.json", map[string]any{
		"custom":      "flag_test.go customValue: int64; Set = strconv.ParseInt(s, 0, 64) (stores the parsed value even on error, returns the raw Go error); String = decimal; Type = custom",
		"custom_bool": "flag_test.go customBoolFlagValue: Set = strconv.ParseBool (raw error); String = true/false; Type = custom-bool; IsBoolFlag = true",
		"tristate":    "bool_test.go triStateValue: Set(\"maybe\") = maybe, else ParseBool (true->true, otherwise false, raw error returned after storing); String = maybe/true/false; Type = version; IsBoolFlag = true",
		"flagvar":     "flag_test.go flagVar: list of strings; Set appends and never fails; String = Go fmt.Sprint of []string ([a b c]); Type = flagVar",
	}, []string{"FLG-160", "FLG-162", "FLG-163", "FLG-165"}, "semantics of the custom Value kinds used by the cases")
}

// copyUpstream copies pflag's LICENSE (pflag ships no golden files).
func copyUpstream(e *emitter, dir string) {
	if dir == "" {
		// Module cache dir of the pflag version this binary was built with.
		out, err := exec.Command("go", "env", "GOMODCACHE").Output()
		if err != nil {
			panic("go env GOMODCACHE: " + err.Error())
		}
		bi, ok := debug.ReadBuildInfo()
		if !ok {
			panic("no build info")
		}
		for _, m := range bi.Deps {
			if m.Path == "github.com/spf13/pflag" {
				dir = filepath.Join(strings.TrimSpace(string(out)), "github.com", "spf13", "pflag@"+m.Version)
			}
		}
	}
	b, err := os.ReadFile(filepath.Join(dir, "LICENSE"))
	if err != nil {
		panic(err)
	}
	e.add("upstream/LICENSE", b, []string{"-"}, "pflag LICENSE (BSD-3-Clause); pflag ships no golden or testdata files")
}
