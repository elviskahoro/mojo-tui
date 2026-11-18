package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/spf13/cobra"
)

// Fixture is a declarative description of a cobra command tree. It is written
// to fixtures/<name>.json so the Mojo tests can build the identical tree.
type Fixture struct {
	Name   string     `json:"name"`
	Config TreeConfig `json:"config"`
	Root   Cmd        `json:"root"`
}

// TreeConfig mirrors cobra's package globals (spec §3.9).
type TreeConfig struct {
	EnablePrefixMatching   bool `json:"enable_prefix_matching,omitempty"`
	EnableCaseInsensitive  bool `json:"enable_case_insensitive,omitempty"`
	EnableTraverseRunHooks bool `json:"enable_traverse_run_hooks,omitempty"`
	DisableCommandSorting  bool `json:"disable_command_sorting,omitempty"`
}

// Group is cobra.Group.
type Group struct {
	ID    string `json:"id"`
	Title string `json:"title"`
}

// ArgsRule is a positional-args validator (spec §3.4).
type ArgsRule struct {
	Kind string     `json:"kind"` // no_args arbitrary only_valid no_duplicates minimum_n maximum_n exact range match_all exact_valid
	N    int        `json:"n,omitempty"`
	Min  int        `json:"min,omitempty"`
	Max  int        `json:"max,omitempty"`
	All  []ArgsRule `json:"all,omitempty"`
}

// Completion is a completion source (spec §3.7).
//
//	nofile: cobra.NoFileCompletions
//	fixed:  cobra.FixedCompletions(values, directive) (input ignored)
//	prefix: values whose text before the tab starts with toComplete, then directive
//	echo:   one candidate "args=<json args> to_complete=<json toComplete>", then directive
type Completion struct {
	Kind      string   `json:"kind"`
	Values    []string `json:"values,omitempty"`
	Directive int      `json:"directive"`
}

// Flag is one pflag definition.
type Flag struct {
	Name                string      `json:"name"`
	Shorthand           string      `json:"shorthand,omitempty"`
	Type                string      `json:"type"` // bool string int count float64 duration stringSlice stringArray intSlice stringToString
	Default             string      `json:"default,omitempty"`
	Usage               string      `json:"usage"`
	NoOptDefVal         string      `json:"no_opt_def_val,omitempty"`
	Persistent          bool        `json:"persistent,omitempty"`
	Hidden              bool        `json:"hidden,omitempty"`
	Deprecated          string      `json:"deprecated,omitempty"`
	ShorthandDeprecated string      `json:"shorthand_deprecated,omitempty"`
	Required            bool        `json:"required,omitempty"`
	FilenameExts        []string    `json:"filename_exts,omitempty"` // MarkFlagFilename (empty list allowed via FilenameAny)
	FilenameAny         bool        `json:"filename_any,omitempty"`  // MarkFlagFilename with no extensions
	Dirname             bool        `json:"dirname,omitempty"`       // MarkFlagDirname
	Custom              string      `json:"custom,omitempty"`        // MarkFlagCustom (bash v1)
	Completion          *Completion `json:"completion,omitempty"`    // RegisterFlagCompletionFunc
}

// FlagGroup is one MarkFlags* call.
type FlagGroup struct {
	Kind  string   `json:"kind"` // required_together one_required mutually_exclusive
	Flags []string `json:"flags"`
}

// CompletionOptions is cobra.CompletionOptions.
type CompletionOptions struct {
	DisableDefaultCmd         bool `json:"disable_default_cmd,omitempty"`
	DisableNoDescFlag         bool `json:"disable_no_desc_flag,omitempty"`
	DisableDescriptions       bool `json:"disable_descriptions,omitempty"`
	HiddenDefaultCmd          bool `json:"hidden_default_cmd,omitempty"`
	DefaultShellCompDirective *int `json:"default_shell_comp_directive,omitempty"`
}

// Cmd is one command. Runnable commands get a run function that writes
// "run: <command_path> args=<json args>\n" to OutOrStdout and returns RunError
// if set. With Hooks, each of the five hooks writes
// "<hook>: <command_path> args=<json args>\n" the same way.
type Cmd struct {
	Use                        string             `json:"use"`
	Aliases                    []string           `json:"aliases,omitempty"`
	SuggestFor                 []string           `json:"suggest_for,omitempty"`
	Short                      string             `json:"short,omitempty"`
	Long                       string             `json:"long,omitempty"`
	Example                    string             `json:"example,omitempty"`
	GroupID                    string             `json:"group_id,omitempty"`
	Groups                     []Group            `json:"groups,omitempty"`
	Version                    string             `json:"version,omitempty"`
	Deprecated                 string             `json:"deprecated,omitempty"`
	Hidden                     bool               `json:"hidden,omitempty"`
	Runnable                   bool               `json:"runnable,omitempty"`
	RunError                   string             `json:"run_error,omitempty"`
	Hooks                      bool               `json:"hooks,omitempty"`
	HookErrors                 map[string]string  `json:"hook_errors,omitempty"` // hook name -> error
	Args                       *ArgsRule          `json:"args,omitempty"`
	ValidArgs                  []string           `json:"valid_args,omitempty"`
	ArgAliases                 []string           `json:"arg_aliases,omitempty"`
	ValidArgsFunction          *Completion        `json:"valid_args_function,omitempty"`
	DisplayName                *string            `json:"display_name,omitempty"` // cobra_annotation_command_display_name
	Annotations                map[string]string  `json:"annotations,omitempty"`
	Flags                      []Flag             `json:"flags,omitempty"`
	FlagGroups                 []FlagGroup        `json:"flag_groups,omitempty"`
	SilenceErrors              bool               `json:"silence_errors,omitempty"`
	SilenceUsage               bool               `json:"silence_usage,omitempty"`
	TraverseChildren           bool               `json:"traverse_children,omitempty"`
	DisableFlagParsing         bool               `json:"disable_flag_parsing,omitempty"`
	DisableFlagsInUseLine      bool               `json:"disable_flags_in_use_line,omitempty"`
	DisableSuggestions         bool               `json:"disable_suggestions,omitempty"`
	DisableAutoGenTag          bool               `json:"disable_auto_gen_tag,omitempty"`
	SuggestionsMinimumDistance int                `json:"suggestions_minimum_distance,omitempty"`
	AllowUnknownFlags          bool               `json:"fparse_err_whitelist_unknown_flags,omitempty"`
	CompletionOptions          *CompletionOptions `json:"completion_options,omitempty"`
	HelpCommandGroupID         string             `json:"help_command_group_id,omitempty"`       // SetHelpCommandGroupID
	CompletionCommandGroupID   string             `json:"completion_command_group_id,omitempty"` // SetCompletionCommandGroupID
	ErrPrefix                  string             `json:"err_prefix,omitempty"`                  // SetErrPrefix
	FlagErrorFormat            string             `json:"flag_error_format,omitempty"`           // SetFlagErrorFunc: fmt.Errorf(format, err) with %w
	HelpTemplate               string             `json:"help_template,omitempty"`
	UsageTemplate              string             `json:"usage_template,omitempty"`
	VersionTemplate            string             `json:"version_template,omitempty"`
	BashCompletionFunction     string             `json:"bash_completion_function,omitempty"`
	Commands                   []Cmd              `json:"commands,omitempty"`
}

func ptr[T any](v T) *T { return &v }

func jsonArgs(a []string) string {
	if a == nil {
		a = []string{}
	}
	b, _ := json.Marshal(a)
	return string(b)
}

func applyConfig(c TreeConfig) {
	cobra.EnablePrefixMatching = c.EnablePrefixMatching
	cobra.EnableCaseInsensitive = c.EnableCaseInsensitive
	cobra.EnableTraverseRunHooks = c.EnableTraverseRunHooks
	cobra.EnableCommandSorting = !c.DisableCommandSorting
}

func resetConfig() { applyConfig(TreeConfig{}) }

// Build creates a fresh cobra tree for the fixture and applies its config.
func (f *Fixture) Build() *cobra.Command {
	applyConfig(f.Config)
	var pairs []pair
	root := buildCmd(&f.Root, &pairs)
	// Flag groups are applied after the whole tree exists so that groups may
	// name inherited persistent flags.
	for _, p := range pairs {
		for _, g := range p.d.FlagGroups {
			switch g.Kind {
			case "required_together":
				p.c.MarkFlagsRequiredTogether(g.Flags...)
			case "one_required":
				p.c.MarkFlagsOneRequired(g.Flags...)
			case "mutually_exclusive":
				p.c.MarkFlagsMutuallyExclusive(g.Flags...)
			default:
				panic("unknown flag group " + g.Kind)
			}
		}
	}
	return root
}

type pair struct {
	d *Cmd
	c *cobra.Command
}

func hookFn(name string, d *Cmd) func(*cobra.Command, []string) error {
	return func(c *cobra.Command, args []string) error {
		fmt.Fprintf(c.OutOrStdout(), "%s: %s args=%s\n", name, c.CommandPath(), jsonArgs(args))
		if e, ok := d.HookErrors[name]; ok {
			return errors.New(e)
		}
		return nil
	}
}

func argsRule(r *ArgsRule) cobra.PositionalArgs {
	switch r.Kind {
	case "no_args":
		return cobra.NoArgs
	case "arbitrary":
		return cobra.ArbitraryArgs
	case "only_valid":
		return cobra.OnlyValidArgs
	case "no_duplicates":
		return cobra.NoDuplicateArgs
	case "minimum_n":
		return cobra.MinimumNArgs(r.N)
	case "maximum_n":
		return cobra.MaximumNArgs(r.N)
	case "exact":
		return cobra.ExactArgs(r.N)
	case "range":
		return cobra.RangeArgs(r.Min, r.Max)
	case "exact_valid":
		return cobra.ExactValidArgs(r.N)
	case "match_all":
		var all []cobra.PositionalArgs
		for i := range r.All {
			all = append(all, argsRule(&r.All[i]))
		}
		return cobra.MatchAll(all...)
	}
	panic("unknown args rule " + r.Kind)
}

func completionFn(c *Completion) cobra.CompletionFunc {
	switch c.Kind {
	case "nofile":
		return cobra.NoFileCompletions
	case "fixed":
		return cobra.FixedCompletions(c.Values, cobra.ShellCompDirective(c.Directive))
	case "prefix":
		return func(_ *cobra.Command, _ []string, toComplete string) ([]cobra.Completion, cobra.ShellCompDirective) {
			var out []cobra.Completion
			for _, v := range c.Values {
				val, _, _ := strings.Cut(v, "\t")
				if strings.HasPrefix(val, toComplete) {
					out = append(out, v)
				}
			}
			return out, cobra.ShellCompDirective(c.Directive)
		}
	case "echo":
		return func(_ *cobra.Command, args []string, toComplete string) ([]cobra.Completion, cobra.ShellCompDirective) {
			tc, _ := json.Marshal(toComplete)
			return []cobra.Completion{"args=" + jsonArgs(args) + " to_complete=" + string(tc)}, cobra.ShellCompDirective(c.Directive)
		}
	}
	panic("unknown completion kind " + c.Kind)
}

func must(err error) {
	if err != nil {
		panic(err)
	}
}

func defineFlag(c *cobra.Command, f *Flag) {
	fs := c.Flags()
	if f.Persistent {
		fs = c.PersistentFlags()
	}
	d := f.Default
	switch f.Type {
	case "bool":
		fs.BoolP(f.Name, f.Shorthand, d == "true", f.Usage)
	case "string":
		fs.StringP(f.Name, f.Shorthand, d, f.Usage)
	case "int":
		n := 0
		if d != "" {
			n, _ = strconv.Atoi(d)
		}
		fs.IntP(f.Name, f.Shorthand, n, f.Usage)
	case "count":
		fs.CountP(f.Name, f.Shorthand, f.Usage)
	case "float64":
		x := 0.0
		if d != "" {
			x, _ = strconv.ParseFloat(d, 64)
		}
		fs.Float64P(f.Name, f.Shorthand, x, f.Usage)
	case "duration":
		var x time.Duration
		if d != "" {
			x, _ = time.ParseDuration(d)
		}
		fs.DurationP(f.Name, f.Shorthand, x, f.Usage)
	case "stringSlice":
		var v []string
		if d != "" {
			v = strings.Split(d, ",")
		}
		fs.StringSliceP(f.Name, f.Shorthand, v, f.Usage)
	case "stringArray":
		var v []string
		if d != "" {
			v = strings.Split(d, ",")
		}
		fs.StringArrayP(f.Name, f.Shorthand, v, f.Usage)
	case "intSlice":
		var v []int
		if d != "" {
			for _, s := range strings.Split(d, ",") {
				n, _ := strconv.Atoi(s)
				v = append(v, n)
			}
		}
		fs.IntSliceP(f.Name, f.Shorthand, v, f.Usage)
	case "stringToString":
		v := map[string]string{}
		if d != "" {
			for _, kv := range strings.Split(d, ",") {
				k, val, _ := strings.Cut(kv, "=")
				v[k] = val
			}
		}
		fs.StringToStringP(f.Name, f.Shorthand, v, f.Usage)
	default:
		panic("unknown flag type " + f.Type)
	}
	fl := fs.Lookup(f.Name)
	if f.NoOptDefVal != "" {
		fl.NoOptDefVal = f.NoOptDefVal
	}
	if f.Hidden {
		must(fs.MarkHidden(f.Name))
	}
	if f.Deprecated != "" {
		must(fs.MarkDeprecated(f.Name, f.Deprecated))
	}
	if f.ShorthandDeprecated != "" {
		must(fs.MarkShorthandDeprecated(f.Name, f.ShorthandDeprecated))
	}
	if f.Required {
		if f.Persistent {
			must(c.MarkPersistentFlagRequired(f.Name))
		} else {
			must(c.MarkFlagRequired(f.Name))
		}
	}
	if len(f.FilenameExts) > 0 || f.FilenameAny {
		if f.Persistent {
			must(c.MarkPersistentFlagFilename(f.Name, f.FilenameExts...))
		} else {
			must(c.MarkFlagFilename(f.Name, f.FilenameExts...))
		}
	}
	if f.Dirname {
		if f.Persistent {
			must(c.MarkPersistentFlagDirname(f.Name))
		} else {
			must(c.MarkFlagDirname(f.Name))
		}
	}
	if f.Custom != "" {
		must(c.MarkFlagCustom(f.Name, f.Custom))
	}
	if f.Completion != nil {
		must(c.RegisterFlagCompletionFunc(f.Name, completionFn(f.Completion)))
	}
}

func buildCmd(d *Cmd, pairs *[]pair) *cobra.Command {
	c := &cobra.Command{
		Use:                        d.Use,
		Aliases:                    d.Aliases,
		SuggestFor:                 d.SuggestFor,
		Short:                      d.Short,
		Long:                       d.Long,
		Example:                    d.Example,
		GroupID:                    d.GroupID,
		Version:                    d.Version,
		Deprecated:                 d.Deprecated,
		Hidden:                     d.Hidden,
		ValidArgs:                  d.ValidArgs,
		ArgAliases:                 d.ArgAliases,
		SilenceErrors:              d.SilenceErrors,
		SilenceUsage:               d.SilenceUsage,
		TraverseChildren:           d.TraverseChildren,
		DisableFlagParsing:         d.DisableFlagParsing,
		DisableFlagsInUseLine:      d.DisableFlagsInUseLine,
		DisableSuggestions:         d.DisableSuggestions,
		DisableAutoGenTag:          d.DisableAutoGenTag,
		SuggestionsMinimumDistance: d.SuggestionsMinimumDistance,
		BashCompletionFunction:     d.BashCompletionFunction,
	}
	if len(d.Annotations) > 0 || d.DisplayName != nil {
		c.Annotations = map[string]string{}
		for k, v := range d.Annotations {
			c.Annotations[k] = v
		}
		if d.DisplayName != nil {
			c.Annotations[cobra.CommandDisplayNameAnnotation] = *d.DisplayName
		}
	}
	if d.Runnable {
		c.RunE = func(cmd *cobra.Command, args []string) error {
			fmt.Fprintf(cmd.OutOrStdout(), "run: %s args=%s\n", cmd.CommandPath(), jsonArgs(args))
			if d.RunError != "" {
				return errors.New(d.RunError)
			}
			return nil
		}
	}
	if d.Hooks {
		c.PersistentPreRunE = hookFn("persistent_pre_run", d)
		c.PreRunE = hookFn("pre_run", d)
		c.PostRunE = hookFn("post_run", d)
		c.PersistentPostRunE = hookFn("persistent_post_run", d)
	}
	if d.Args != nil {
		c.Args = argsRule(d.Args)
	}
	if d.ValidArgsFunction != nil {
		c.ValidArgsFunction = completionFn(d.ValidArgsFunction)
	}
	if d.AllowUnknownFlags {
		c.FParseErrWhitelist.UnknownFlags = true
	}
	if o := d.CompletionOptions; o != nil {
		c.CompletionOptions.DisableDefaultCmd = o.DisableDefaultCmd
		c.CompletionOptions.DisableNoDescFlag = o.DisableNoDescFlag
		c.CompletionOptions.DisableDescriptions = o.DisableDescriptions
		c.CompletionOptions.HiddenDefaultCmd = o.HiddenDefaultCmd
		if o.DefaultShellCompDirective != nil {
			c.CompletionOptions.SetDefaultShellCompDirective(cobra.ShellCompDirective(*o.DefaultShellCompDirective))
		}
	}
	for _, g := range d.Groups {
		c.AddGroup(&cobra.Group{ID: g.ID, Title: g.Title})
	}
	if d.ErrPrefix != "" {
		c.SetErrPrefix(d.ErrPrefix)
	}
	if d.FlagErrorFormat != "" {
		format := d.FlagErrorFormat
		c.SetFlagErrorFunc(func(_ *cobra.Command, err error) error { return fmt.Errorf(format, err) })
	}
	if d.HelpTemplate != "" {
		c.SetHelpTemplate(d.HelpTemplate)
	}
	if d.UsageTemplate != "" {
		c.SetUsageTemplate(d.UsageTemplate)
	}
	if d.VersionTemplate != "" {
		c.SetVersionTemplate(d.VersionTemplate)
	}
	for i := range d.Flags {
		defineFlag(c, &d.Flags[i])
	}
	*pairs = append(*pairs, pair{d, c})
	for i := range d.Commands {
		c.AddCommand(buildCmd(&d.Commands[i], pairs))
	}
	if d.HelpCommandGroupID != "" {
		c.SetHelpCommandGroupID(d.HelpCommandGroupID)
	}
	if d.CompletionCommandGroupID != "" {
		c.SetCompletionCommandGroupID(d.CompletionCommandGroupID)
	}
	return c
}
