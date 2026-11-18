package main

import (
	"bytes"
	"errors"
	"fmt"
	"sort"
	"strconv"
	"strings"

	"github.com/spf13/pflag"
)

// FlagDef is one flag of a case. It is written into every golden as "input"
// so a port can rebuild the same set.
type FlagDef struct {
	Kind  string `json:"kind"`
	Name  string `json:"name"`
	Short string `json:"short,omitempty"`
	// Default is text applied with Set on a temporary value of the kind; the
	// resulting native value is the definer's default. Absent = Go zero value.
	Default *string `json:"default,omitempty"`
	Usage   string  `json:"usage"`
	// Formats is the time layout list (kind "time" only; absent = RFC3339Nano, RFC1123Z).
	Formats []string `json:"formats,omitempty"`
	// NoOptDefVal, when present, overwrites the field after definition.
	NoOptDefVal         *string `json:"no_opt_def_val,omitempty"`
	Hidden              bool    `json:"hidden,omitempty"`
	Deprecated          string  `json:"deprecated,omitempty"`
	ShorthandDeprecated string  `json:"shorthand_deprecated,omitempty"`
}

// SetDef configures the FlagSet.
type SetDef struct {
	Name         string `json:"name"`
	SortFlags    bool   `json:"sort_flags"`
	Interspersed bool   `json:"interspersed"`
	// UnknownFlags: "error" | "ignore" | "pass" (UnknownFlagsHandling) or
	// "ignore_bool" (the deprecated UnknownFlags bool = true).
	UnknownFlags string `json:"unknown_flags"`
	// Normalizer: identity | word_sep_dot | alias_old_valid | alias_dir_src.
	Normalizer string `json:"normalizer"`
	// NormalizerAfter: the normalizer is installed after this many flags were
	// defined (0 = before any flag).
	NormalizerAfter int `json:"normalizer_after,omitempty"`
}

// Case is a parse scenario.
type Case struct {
	Name  string    `json:"name"`
	Set   SetDef    `json:"set"`
	Flags []FlagDef `json:"flags"`
	// PreParses are earlier Parse calls on the same set (results not recorded
	// except through the final state).
	PreParses [][]string `json:"pre_parses,omitempty"`
	Args      []string   `json:"args"`
	// Mode: "parse" (default) or "parse_all" (callback records pairs and
	// returns an error `callback rejected <value>` when value == ParseAllFailOn).
	Mode           string `json:"mode,omitempty"`
	ParseAllFailOn string `json:"parse_all_fail_on,omitempty"`
	// SetCalls are FlagSet.Set(name, value) calls made after defining flags and
	// before parsing; each call's error (or null) is recorded.
	SetCalls [][2]string `json:"set_calls,omitempty"`

	reqs    []string // requirement ids for MANIFEST
	desc    string
	usages  bool // record FlagUsagesWrapped for every width
	devTags bool // case encodes upstream behaviour the spec marks as Deviation
}

func defaultSet() SetDef {
	return SetDef{Name: "test", SortFlags: true, Interspersed: true, UnknownFlags: "error", Normalizer: "identity"}
}

// callbackLog records func/boolfunc and parse_all callback calls.
type callbackLog struct {
	calls [][2]string
}

func normalizerFor(name string) func(*pflag.FlagSet, string) pflag.NormalizedName {
	dot := func(s string) string {
		s = strings.ReplaceAll(s, "-", ".")
		return strings.ReplaceAll(s, "_", ".")
	}
	switch name {
	case "", "identity":
		return nil
	case "word_sep_dot":
		return func(_ *pflag.FlagSet, n string) pflag.NormalizedName { return pflag.NormalizedName(dot(n)) }
	case "alias_old_valid":
		return func(_ *pflag.FlagSet, n string) pflag.NormalizedName {
			n = dot(n)
			if n == dot("old-valid_flag") {
				n = dot("valid-flag")
			}
			return pflag.NormalizedName(n)
		}
	case "alias_dir_src":
		return func(_ *pflag.FlagSet, n string) pflag.NormalizedName {
			if n == "dir" {
				n = "src"
			}
			return pflag.NormalizedName(n)
		}
	}
	panic("unknown normalizer " + name)
}

// ---- custom values (fixture semantics are listed in fixtures/custom_kinds.json)

type customValue int64 // flag_test.go customValue

func (cv *customValue) String() string { return fmt.Sprintf("%v", int64(*cv)) }
func (cv *customValue) Set(s string) error {
	v, err := strconv.ParseInt(s, 0, 64)
	*cv = customValue(v)
	return err
}
func (cv *customValue) Type() string { return "custom" }

type customBool bool // flag_test.go customBoolFlagValue

func (cv *customBool) String() string { return strconv.FormatBool(bool(*cv)) }
func (cv *customBool) Set(s string) error {
	v, err := strconv.ParseBool(s)
	*cv = customBool(v)
	return err
}
func (cv *customBool) Type() string     { return "custom-bool" }
func (cv *customBool) IsBoolFlag() bool { return true }

type triState int // bool_test.go triStateValue

func (v *triState) IsBoolFlag() bool { return true }
func (v *triState) Set(s string) error {
	if s == "maybe" {
		*v = 2
		return nil
	}
	b, err := strconv.ParseBool(s)
	if b {
		*v = 1
	} else {
		*v = 0
	}
	return err
}
func (v *triState) String() string {
	if *v == 2 {
		return "maybe"
	}
	return strconv.FormatBool(*v == 1)
}
func (v *triState) Type() string { return "version" }

type flagVar []string // flag_test.go flagVar

func (f *flagVar) String() string     { return fmt.Sprint([]string(*f)) }
func (f *flagVar) Set(v string) error { *f = append(*f, v); return nil }
func (f *flagVar) Type() string       { return "flagVar" }

var customKinds = map[string]func() pflag.Value{
	"custom":      func() pflag.Value { return new(customValue) },
	"custom_bool": func() pflag.Value { return new(customBool) },
	"tristate":    func() pflag.Value { return new(triState) },
	"flagvar":     func() pflag.Value { return new(flagVar) },
}

// buildSet constructs the FlagSet of a case. Definition panics are captured.
func buildSet(c *Case, out *bytes.Buffer, log *callbackLog) (fs *pflag.FlagSet, defErr *string) {
	sd := c.Set
	fs = pflag.NewFlagSet(sd.Name, pflag.ContinueOnError)
	fs.SetOutput(out)
	fs.SortFlags = sd.SortFlags
	fs.SetInterspersed(sd.Interspersed)
	switch sd.UnknownFlags {
	case "", "error":
	case "ignore":
		fs.ParseErrorsAllowlist.UnknownFlagsHandling = pflag.IgnoreUnknownFlag
	case "ignore_bool":
		fs.ParseErrorsAllowlist.UnknownFlags = true
	case "pass":
		fs.ParseErrorsAllowlist.UnknownFlagsHandling = pflag.PassUnknownFlagToArgs
	default:
		panic("unknown policy " + sd.UnknownFlags)
	}
	norm := normalizerFor(sd.Normalizer)
	defer func() {
		if r := recover(); r != nil {
			s := fmt.Sprint(r)
			defErr = &s
		}
	}()
	for i, fd := range c.Flags {
		if norm != nil && i == sd.NormalizerAfter {
			fs.SetNormalizeFunc(norm)
		}
		defineFlag(fs, fd, log)
	}
	if norm != nil && sd.NormalizerAfter >= len(c.Flags) {
		fs.SetNormalizeFunc(norm)
	}
	return fs, nil
}

func defineFlag(fs *pflag.FlagSet, fd FlagDef, log *callbackLog) {
	var f *pflag.Flag
	switch {
	case fd.Kind == "func" || fd.Kind == "boolfunc":
		name := fd.Name
		cb := func(v string) error {
			log.calls = append(log.calls, [2]string{name, v})
			if v == "bad" {
				return errors.New("callback rejected bad")
			}
			return nil
		}
		if fd.Kind == "func" {
			fs.FuncP(fd.Name, fd.Short, fd.Usage, cb)
		} else {
			fs.BoolFuncP(fd.Name, fd.Short, fd.Usage, cb)
		}
		f = fs.Lookup(fd.Name)
	case customKinds[fd.Kind] != nil:
		v := customKinds[fd.Kind]()
		if fd.Default != nil {
			if err := v.Set(*fd.Default); err != nil {
				panic("fixture bug: custom default")
			}
		}
		f = fs.VarPF(v, fd.Name, fd.Short, fd.Usage)
	default:
		ki, ok := kinds[fd.Kind]
		if !ok {
			panic("unknown kind " + fd.Kind)
		}
		var d any
		if fd.Default != nil {
			d = nativeDefault(fd.Kind, *fd.Default, fd.Formats)
		}
		f = ki.define(fs, fd.Name, fd.Short, fd.Usage, d, fd.Formats)
	}
	if f == nil {
		return
	}
	if fd.NoOptDefVal != nil {
		f.NoOptDefVal = *fd.NoOptDefVal
	}
	if fd.Deprecated != "" {
		if err := fs.MarkDeprecated(fd.Name, fd.Deprecated); err != nil {
			panic(err)
		}
	}
	if fd.ShorthandDeprecated != "" {
		if err := fs.MarkShorthandDeprecated(fd.Name, fd.ShorthandDeprecated); err != nil {
			panic(err)
		}
	}
	if fd.Hidden {
		if err := fs.MarkHidden(fd.Name); err != nil {
			panic(err)
		}
	}
}

// ---- results

// ErrInfo is an error with its Go type and accessor values (FLG-144).
type ErrInfo struct {
	Message string `json:"message"`
	GoType  string `json:"go_type"`
	// Kind: HELP | NOT_EXIST | NO_SUCH_FLAG | UNKNOWN_FLAG | UNKNOWN_SHORTHAND |
	// VALUE_REQUIRED | INVALID_VALUE | INVALID_SYNTAX | CALLBACK | OTHER
	Kind                string  `json:"kind"`
	IsUsageError        bool    `json:"is_usage_error"`
	SpecifiedName       *string `json:"specified_name,omitempty"`
	SpecifiedShorthands *string `json:"specified_shorthands,omitempty"`
	Flag                *string `json:"flag,omitempty"`
	Value               *string `json:"value,omitempty"`
	Cause               *string `json:"cause,omitempty"`
	SpecifiedFlag       *string `json:"specified_flag,omitempty"`
}

func sp(s string) *string { return &s }

func errInfo(err error) *ErrInfo {
	if err == nil {
		return nil
	}
	e := &ErrInfo{Message: err.Error(), GoType: fmt.Sprintf("%T", err), Kind: "OTHER"}
	var ne *pflag.NotExistError
	var vr *pflag.ValueRequiredError
	var iv *pflag.InvalidValueError
	var is *pflag.InvalidSyntaxError
	switch {
	case errors.Is(err, pflag.ErrHelp):
		e.Kind = "HELP"
	case errors.As(err, &ne):
		e.SpecifiedName = sp(ne.GetSpecifiedName())
		e.SpecifiedShorthands = sp(ne.GetSpecifiedShortnames())
		switch m := e.Message; {
		case strings.HasPrefix(m, "unknown flag: "):
			e.Kind = "UNKNOWN_FLAG"
		case strings.HasPrefix(m, "unknown shorthand flag: "):
			e.Kind = "UNKNOWN_SHORTHAND"
		case strings.HasPrefix(m, "no such flag -"):
			e.Kind = "NO_SUCH_FLAG"
		default:
			e.Kind = "NOT_EXIST"
		}
	case errors.As(err, &vr):
		e.Kind = "VALUE_REQUIRED"
		e.Flag = sp(vr.GetFlag().Name)
		e.SpecifiedName = sp(vr.GetSpecifiedName())
		e.SpecifiedShorthands = sp(vr.GetSpecifiedShortnames())
	case errors.As(err, &iv):
		e.Kind = "INVALID_VALUE"
		e.Flag = sp(iv.GetFlag().Name)
		e.Value = sp(iv.GetValue())
		e.Cause = sp(iv.Unwrap().Error())
	case errors.As(err, &is):
		e.Kind = "INVALID_SYNTAX"
		e.SpecifiedFlag = sp(is.GetSpecifiedFlag())
	case strings.HasPrefix(e.Message, "callback rejected"):
		e.Kind = "CALLBACK"
	}
	switch e.Kind {
	case "UNKNOWN_FLAG", "UNKNOWN_SHORTHAND", "VALUE_REQUIRED", "INVALID_VALUE", "INVALID_SYNTAX":
		e.IsUsageError = true
	}
	return e
}

// FlagState is a flag's observable state after the parse.
type FlagState struct {
	Name                string              `json:"name"`
	Shorthand           string              `json:"shorthand"`
	Type                string              `json:"type"`
	Value               string              `json:"value"` // Value.String()
	DefValue            string              `json:"def_value"`
	NoOptDefVal         string              `json:"no_opt_def_val"`
	Changed             bool                `json:"changed"`
	Hidden              bool                `json:"hidden"`
	Deprecated          string              `json:"deprecated"`
	ShorthandDeprecated string              `json:"shorthand_deprecated"`
	Annotations         map[string][]string `json:"annotations,omitempty"`
	Getter              *GetterResult       `json:"getter,omitempty"`
}

// GetterResult is the typed getter's result (see encodeNative for the format).
type GetterResult struct {
	Value any     `json:"value,omitempty"`
	Error *string `json:"error,omitempty"`
}

// Result is what a parse case produces.
type Result struct {
	DefinitionPanic *string     `json:"definition_panic,omitempty"`
	SetCallErrors   []*ErrInfo  `json:"set_call_errors,omitempty"`
	Error           *ErrInfo    `json:"error"`
	Output          string      `json:"output"`
	Parsed          bool        `json:"parsed"`
	Args            []string    `json:"args"`
	NArg            int         `json:"n_arg"`
	ArgsLenAtDash   int         `json:"args_len_at_dash"`
	NFlag           int         `json:"n_flag"`
	VisitAll        []string    `json:"visit_all_order"`
	Visit           []string    `json:"visit_order"`
	Callbacks       [][2]string `json:"callbacks"`
	Flags           []FlagState `json:"flags"`
	// FlagUsages is FlagUsagesWrapped(0); Usages has every width in usageWidths when requested.
	FlagUsages string            `json:"flag_usages"`
	Usages     map[string]string `json:"usages_wrapped,omitempty"`
}

var usageWidths = []int{0, 20, 40, 60, 80, 120}

// runCase executes a case. dev reports whether a FLG-225 sorted rendering was used.
func runCase(c *Case) (res Result, dev bool) {
	var out bytes.Buffer
	log := &callbackLog{}
	fs, defErr := buildSet(c, &out, log)
	res.DefinitionPanic = defErr
	if defErr != nil {
		res.Output = out.String()
		res.Args = []string{}
		res.Callbacks = [][2]string{}
		res.Flags = []FlagState{}
		res.VisitAll = []string{}
		res.Visit = []string{}
		res.FlagUsages = fs.FlagUsages()
		return res, false
	}
	for _, sc := range c.SetCalls {
		res.SetCallErrors = append(res.SetCallErrors, errInfo(fs.Set(sc[0], sc[1])))
	}
	for _, pre := range c.PreParses {
		_ = fs.Parse(pre)
	}
	var err error
	switch c.Mode {
	case "", "parse":
		err = fs.Parse(c.Args)
	case "parse_all":
		err = fs.ParseAll(c.Args, func(f *pflag.Flag, v string) error {
			log.calls = append(log.calls, [2]string{f.Name, v})
			if c.ParseAllFailOn != "" && v == c.ParseAllFailOn {
				return errors.New("callback rejected " + v)
			}
			return nil
		})
	default:
		panic("mode " + c.Mode)
	}
	res.Error = errInfo(err)
	res.Output = out.String()
	res.Parsed = fs.Parsed()
	res.Args = append([]string{}, fs.Args()...)
	res.NArg = fs.NArg()
	res.ArgsLenAtDash = fs.ArgsLenAtDash()
	res.NFlag = fs.NFlag()
	res.Callbacks = append([][2]string{}, log.calls...)
	res.VisitAll = []string{}
	res.Visit = []string{}
	fs.Visit(func(f *pflag.Flag) { res.Visit = append(res.Visit, f.Name) })
	fs.VisitAll(func(f *pflag.Flag) {
		res.VisitAll = append(res.VisitAll, f.Name)
		st, d := flagState(fs, f)
		dev = dev || d
		res.Flags = append(res.Flags, st)
	})
	if res.Flags == nil {
		res.Flags = []FlagState{}
	}
	res.FlagUsages = fs.FlagUsages()
	if c.usages {
		res.Usages = map[string]string{}
		for _, w := range usageWidths {
			res.Usages[strconv.Itoa(w)] = fs.FlagUsagesWrapped(w)
		}
	}
	return res, dev
}

func flagState(fs *pflag.FlagSet, f *pflag.Flag) (FlagState, bool) {
	v, dev := valueString(f)
	st := FlagState{
		Name: f.Name, Shorthand: f.Shorthand, Type: f.Value.Type(), Value: v,
		DefValue: f.DefValue, NoOptDefVal: f.NoOptDefVal, Changed: f.Changed,
		Hidden: f.Hidden, Deprecated: f.Deprecated, ShorthandDeprecated: f.ShorthandDeprecated,
	}
	if len(f.Annotations) > 0 {
		st.Annotations = f.Annotations
	}
	if ki, ok := kinds[st.Type]; ok && ki.get != nil {
		gv, err := ki.get(fs, f.Name)
		if err != nil {
			st.Getter = &GetterResult{Error: sp(err.Error())}
		} else {
			st.Getter = &GetterResult{Value: encodeNative(gv)}
		}
	}
	return st, dev
}

// sortedKeys returns map keys in byte order.
func sortedKeys[T any](m map[string]T) []string {
	ks := make([]string, 0, len(m))
	for k := range m {
		ks = append(ks, k)
	}
	sort.Strings(ks)
	return ks
}
