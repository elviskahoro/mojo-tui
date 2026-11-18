package main

import (
	"errors"
	"fmt"
	"io"
	"time"

	"charm.land/fang/v2"
	"github.com/spf13/cobra"
	"github.com/spf13/pflag"
)

type run struct {
	name string
	args []string
	ids  string
	desc string
	opts []fang.Option // replaces the scenario options when non-nil
	// extended runs are rendered only in the plain W=45 and W=80 sets.
	extended bool
}

type scenario struct {
	name   string
	desc   string
	ids    string
	mk     func() *cobra.Command
	opts   []fang.Option
	runs   []run
	shared bool // one root reused for every run (upstream toMkroot semantics)
	flat   bool // single run written as <scenario>.golden (upstream layout)
	color  int  // 1: rendered in the full colour set, 2: also in the small set
	narrow bool // also rendered at W=30 and with W unset
}

// exercise mirrors fang_test.go's exercise(): error, version, help.
func exercise(extra ...run) []run {
	return append([]run{
		{name: "error", args: []string{"--nope-nope-nope"}, ids: "CLI-191,CLI-192,CLI-193,CLI-194,CLI-195"},
		{name: "version", args: []string{"--version"}, ids: "CLI-020,CLI-021,CLI-022"},
		{name: "help", args: []string{"--help"}, ids: "CLI-141,CLI-142,CLI-143,CLI-144,CLI-149,CLI-157,CLI-159,CLI-160,CLI-165"},
	}, extra...)
}

func scenarios() []scenario {
	var s []scenario

	// ---- upstream fang_test.go TestSetup cases, reproduced exactly ----

	s = append(s, scenario{
		name: "simple", desc: "upstream TestSetup/simple (root Use only)", shared: true,
		mk: func() *cobra.Command { return &cobra.Command{Use: "simple"} }, runs: exercise(), color: 2, narrow: true,
	})

	s = append(s, scenario{
		name: "custom_error_handler", desc: "upstream TestSetup/custom error handler", flat: true, shared: true,
		ids: "CLI-196,CLI-197", mk: func() *cobra.Command { return &cobra.Command{Use: "simple"} },
		opts: []fang.Option{fang.WithErrorHandler(func(w io.Writer, _ fang.Styles, err error) {
			_, _ = fmt.Fprintf(w, "Custom error handler: %v\n", err)
		})},
		runs: []run{{name: "custom_error_handler", args: []string{"nope"}}},
	})

	s = append(s, scenario{
		name: "complete", desc: "upstream TestSetup/complete (Short+Long), plus man -h on the same root", shared: true,
		mk: func() *cobra.Command {
			return &cobra.Command{Use: "simple", Short: "Short help", Long: "Long help"}
		},
		runs:  exercise(run{name: "man", args: []string{"man", "-h"}, ids: "CLI-005,CLI-040,CLI-042,CLI-043"}),
		color: 1, narrow: true,
	})

	s = append(s, scenario{
		name: "use_with_args", desc: "upstream TestSetup/use with args", shared: true, ids: "CLI-145,CLI-147",
		mk: func() *cobra.Command {
			return &cobra.Command{Use: "simple [args] [something-else]", Short: "Short help", Long: "Long help"}
		},
		runs: exercise(), color: 1, narrow: true,
	})

	s = append(s, scenario{
		name: "without_completions", desc: "upstream TestSetup/without completions (Args NoArgs); completion run is skipped upstream, active here", shared: true,
		ids: "CLI-061", mk: func() *cobra.Command {
			return &cobra.Command{Use: "simple", Short: "no completions", Args: cobra.NoArgs}
		},
		opts: []fang.Option{fang.WithoutCompletions()},
		runs: exercise(run{name: "completion", args: []string{"completion"}, desc: "upstream skips this sub-test; spec 5.1 expects an unknown-command error"}),
	})

	s = append(s, scenario{
		name: "without_manpage", desc: "upstream TestSetup/without manpage (Args NoArgs); man run is skipped upstream (stale golden, CLI-047), active here", shared: true,
		mk: func() *cobra.Command {
			return &cobra.Command{Use: "simple", Short: "no manpages", Args: cobra.NoArgs}
		},
		opts: []fang.Option{fang.WithoutManpage()},
		runs: exercise(run{name: "man", args: []string{"man"}, ids: "CLI-047", desc: "spec 5.1 expects unknown command \"man\" for \"simple\""}),
	})

	s = append(s, scenario{
		name: "without_version", desc: "upstream TestSetup/without version", flat: true, shared: true, ids: "CLI-026",
		mk:   func() *cobra.Command { return &cobra.Command{Use: "simple"} },
		opts: []fang.Option{fang.WithoutVersion()},
		runs: []run{{name: "without_version", args: []string{"--version"}}},
	})

	s = append(s, scenario{
		name: "with_version_and_hash", desc: "upstream TestSetup/with version and hash (v1.2.3, commit aaabbb is too short)", shared: true,
		ids: "CLI-023", mk: func() *cobra.Command { return &cobra.Command{Use: "simple"} },
		opts: []fang.Option{fang.WithVersion("v1.2.3"), fang.WithCommit("aaabbb")},
		runs: exercise(),
	})

	s = append(s, scenario{
		name: "with_flags", desc: "upstream TestSetup/with flags", ids: "CLI-159,CLI-160,CLI-162,CLI-163,CLI-164",
		mk: upstreamWithFlags, runs: exercise(), color: 2,
	})

	s = append(s, scenario{
		name: "with_subcommands", desc: "upstream TestSetup/with subcommands", ids: "CLI-146,CLI-156,CLI-170",
		mk: upstreamWithSubcommands,
		runs: exercise(
			run{name: "help-sub", args: []string{"sub1", "--help"}},
			run{name: "help-sub-sub", args: []string{"sub1", "sub2", "--help"}, ids: "CLI-229"},
		),
		color: 1,
	})

	s = append(s, scenario{
		name: "with_command_groups", desc: "upstream TestSetup/with command groups", ids: "CLI-158,CLI-236",
		mk: upstreamWithGroups, runs: exercise(), color: 1,
	})

	s = append(s, scenario{
		name: "with_help_sections", desc: "upstream TestSetup/with help sections", flat: true, ids: "CLI-168,CLI-169",
		mk: func() *cobra.Command {
			cmd := &cobra.Command{Use: "simple", Short: "Short help"}
			cmd.Flags().Bool("verbose-output", false, "Print more output")
			return cmd
		},
		opts: []fang.Option{fang.WithHelpSections(func(*cobra.Command) []fang.HelpSection {
			return []fang.HelpSection{{
				Title: "environment",
				Items: []fang.HelpItem{
					{Name: "APP_DEBUG", Description: "Enable debug mode"},
					{Name: "APP_LOG_LEVEL", Description: "Set the log level"},
				},
				Text: "Variables override flags.",
			}}
		})},
		runs:  []run{{name: "with_help_sections", args: []string{"--help"}}},
		color: 2,
	})

	s = append(s, scenario{
		name: "with_examples", desc: "upstream TestSetup/with examples", ids: "CLI-147,CLI-150,CLI-151,CLI-152,CLI-153,CLI-154,CLI-155",
		mk: upstreamWithExamples, runs: exercise(), color: 2, narrow: true,
	})

	s = append(s, scenario{
		name: "with_multiline_flag_descriptions", desc: "upstream TestSetup/with multiline flag descriptions",
		ids: "CLI-125,CLI-161,CLI-162,CLI-166", mk: upstreamMultiline, runs: exercise(), color: 1, narrow: true,
	})

	// ---- additional trees ----

	s = append(s, appScenario())

	s = append(s, scenario{
		name: "version_shorthand_taken", desc: "root defines its own -v (verbose); version flag loses its shorthand",
		ids: "CLI-020,CLI-028",
		mk: func() *cobra.Command {
			c := &cobra.Command{Use: "vee", Short: "Uses -v for verbose", RunE: func(cmd *cobra.Command, _ []string) error {
				v, _ := cmd.Flags().GetBool("verbose")
				_, _ = fmt.Fprintf(cmd.OutOrStdout(), "verbose=%v\n", v)
				return nil
			}}
			c.Flags().BoolP("verbose", "v", false, "verbose output")
			return c
		},
		opts: []fang.Option{fang.WithVersion("1.0.0")},
		runs: []run{
			{name: "help", args: []string{"--help"}},
			{name: "version-long", args: []string{"--version"}},
			{name: "dash-v", args: []string{"-v"}, desc: "-v is the user's verbose flag"},
		},
	})

	s = append(s, scenario{
		name: "wide", desc: "CJK and accented text in descriptions, flags, examples and sections",
		ids: "CLI-171,CLI-241,CLI-120,CLI-123",
		mk: func() *cobra.Command {
			c := &cobra.Command{
				Use:   "wide",
				Short: "宽字符 short",
				Long:  "日本語のテキストと English text mixed together, long enough to wrap: 漢字漢字漢字漢字漢字漢字漢字漢字漢字漢字.",
				Example: `wide --名前 太郎
wide list "引用された 文字列"
# コメント 行
été wide`,
				Run: func(*cobra.Command, []string) {},
			}
			c.Flags().String("名前", "", "名前を指定します")
			c.Flags().StringP("lang", "l", "日本語", "été chaud: language")
			c.Flags().Bool("ascii", false, "ÉTÉ IS UPPER")
			c.AddCommand(&cobra.Command{Use: "list", Short: "一覧を表示する", Run: func(*cobra.Command, []string) {}})
			c.AddCommand(&cobra.Command{Use: "show [名前]", Short: "été: show one", Run: func(*cobra.Command, []string) {}})
			return c
		},
		opts: []fang.Option{fang.WithVersion("1.0"), fang.WithHelpSections(func(*cobra.Command) []fang.HelpSection {
			return []fang.HelpSection{{Title: "環境変数", Items: []fang.HelpItem{{Name: "名前_ENV", Description: "環境"}}}}
		})},
		runs: []run{
			{name: "help", args: []string{"--help"}},
			{name: "error-unknown-command", args: []string{"一覧"}, desc: "unknown command with CJK name"},
		},
		color: 1, narrow: true,
	})

	s = append(s, examplesScenario())
	s = append(s, scenario{
		name: "example_empty_assignment", desc: "example line `FOO= example`: upstream styleExample indexes right[0] of an empty value and panics (help.go#L338); the port must not crash",
		ids: "CLI-154",
		mk: func() *cobra.Command {
			return &cobra.Command{Use: "example", Short: "Short help", Example: "FOO= example"}
		},
		runs: []run{{name: "help", args: []string{"--help"}}},
	})
	s = append(s, sectionsScenario())
	s = append(s, groupsScenario())

	s = append(s, scenario{
		name: "noargs_nonrunnable", desc: "fresh (unshared) non-runnable root with Args NoArgs: positional args print help instead of an error",
		ids: "CLI-197,CLI-233",
		mk: func() *cobra.Command {
			c := &cobra.Command{Use: "simple", Short: "no args", Args: cobra.NoArgs}
			c.AddCommand(&cobra.Command{Use: "sub", Short: "a sub command", Run: func(*cobra.Command, []string) {}})
			return c
		},
		runs: []run{
			{name: "extra-arg", args: []string{"extra"}},
			{name: "completion-disabled", args: []string{"completion"}, opts: []fang.Option{fang.WithoutCompletions()}, ids: "CLI-061"},
			{name: "man-disabled", args: []string{"man"}, opts: []fang.Option{fang.WithoutManpage()}},
		},
	})

	s = append(s, scenario{
		name: "root_args_nil", desc: "non-runnable root with Args unset (legacy validation): positional args are an unknown-command error",
		ids: "CLI-197,CLI-233",
		mk: func() *cobra.Command {
			c := &cobra.Command{Use: "simple", Short: "legacy args"}
			c.AddCommand(&cobra.Command{Use: "sub", Short: "a sub command", Run: func(*cobra.Command, []string) {}})
			return c
		},
		runs: []run{
			{name: "extra-arg", args: []string{"extra"}},
			{name: "completion-disabled", args: []string{"completion"}, opts: []fang.Option{fang.WithoutCompletions()}, ids: "CLI-061"},
			{name: "man-disabled", args: []string{"man"}, opts: []fang.Option{fang.WithoutManpage()}},
			{name: "no-args", args: []string{}},
		},
	})

	s = append(s, scenario{
		name: "long_description", desc: "multi-paragraph Long text with a very long word; wraps at W",
		ids: "CLI-142",
		mk: func() *cobra.Command {
			return &cobra.Command{
				Use:   "longdesc",
				Short: "ignored because Long is set",
				Long: "This command has a long description that needs to wrap across several lines at every width we test.\n\n" +
					"Second paragraph after a blank line.\n" +
					"  Indented line kept as is.\n" +
					"averyveryveryveryveryveryveryveryverylongwordwithoutanyspacesatall end",
			}
		},
		runs:   []run{{name: "help", args: []string{"--help"}}, {name: "no-args", args: []string{}, ids: "CLI-233", desc: "non-runnable root with no args prints help"}},
		narrow: true,
	})

	s = append(s, scenario{
		name: "options_order", desc: "later options override earlier ones",
		ids: "CLI-002",
		mk:  func() *cobra.Command { return &cobra.Command{Use: "order"} },
		runs: []run{
			{name: "version-later-wins", args: []string{"--version"}, opts: []fang.Option{fang.WithVersion("1.0.0"), fang.WithVersion("2.0.0")}},
			{name: "without-then-with-version", args: []string{"--version"}, opts: []fang.Option{fang.WithoutVersion(), fang.WithVersion("2.0.0")}, ids: "CLI-026", desc: "WithVersion does not undo WithoutVersion"},
			{name: "with-then-without-completions-help", args: []string{"--help"}, opts: []fang.Option{fang.WithVersion("1"), fang.WithoutCompletions(), fang.WithoutManpage()}, ids: "CLI-061"},
			{name: "without-everything-help", args: []string{"--help"}, opts: []fang.Option{fang.WithoutVersion(), fang.WithoutCompletions(), fang.WithoutManpage()}, ids: "CLI-061,CLI-146", desc: "no subcommands at all: no COMMANDS section, no [command]"},
		},
	})

	return s
}

func upstreamWithFlags() *cobra.Command {
	cmd := &cobra.Command{Use: "simple", Short: "Short help", Long: "Long help"}
	cmd.Flags().String("string1", "default-value", "a string flag")
	cmd.Flags().String("string2", "", "a string flag")
	cmd.Flags().StringP("string3", "s", "", "a string flag")
	cmd.Flags().Int("int1", 0, "an int flag")
	cmd.Flags().Int("int2", 10, "an int flag")
	cmd.Flags().IntP("int3", "i", 10, "an int flag")
	cmd.Flags().Float64("float1", 0, "a float flag")
	cmd.Flags().Float64("float2", 10, "a float flag")
	cmd.Flags().Float64P("float3", "f", 10, "a float flag")
	cmd.Flags().Bool("bool1", false, "a bool flag")
	cmd.Flags().Bool("bool2", true, "a bool flag")
	cmd.Flags().BoolP("bool3", "b", true, "a bool flag")
	cmd.Flags().BoolP("hidden", "z", true, "a bool flag")
	cmd.Flags().Bool("no-help", false, "")
	_ = cmd.Flags().MarkHidden("hidden")
	return cmd
}

func upstreamWithSubcommands() *cobra.Command {
	cmd := &cobra.Command{Use: "simple", Short: "Short help"}
	sub := &cobra.Command{Use: "sub1", Short: "a sub command", Example: `simple sub1 some args`}
	sub.AddCommand(&cobra.Command{Use: "sub2 [args]", Short: "yet another sub command", Example: `simple sub1 sub2 args --help`})
	cmd.AddCommand(sub)
	return cmd
}

func upstreamWithGroups() *cobra.Command {
	cmd := &cobra.Command{Use: "simple", Short: "Short help"}
	cmd.AddGroup(&cobra.Group{ID: "1", Title: "First group"})
	cmd.AddGroup(&cobra.Group{ID: "2", Title: "Second group"})
	cmd.AddCommand(&cobra.Command{Use: "sub-cmd", Short: "a sub command"})
	cmd.AddCommand(&cobra.Command{Use: "sub-cmd-2", Short: "a sub command", GroupID: "1"})
	cmd.AddCommand(&cobra.Command{Use: "sub-cmd-3", Short: "a sub command", GroupID: "2"})
	return cmd
}

const upstreamExample = `
# Run it:
example

# Run it with some arguments:
FOO=bar ZAZ="quoted value" example --name=Carlos -a -s Becker -a

# Run a subcommand with an argument:
example sub --async --name=xyz --async arguments

# Run with a quoted string:
example sub "quoted string"

# Mix and match:
example sub "multi-word quoted string" --name "another quoted string" -a

# Multi-line:
ENV_A=0 ENV_B=0 ENV_C=0 \
  CERT_FILE=/path/to/chain.pem KEY_FILE=/path/to/key.pem \
  example sub "quoted argument"

# Run a subcommand's subcommand with an argument:
example sub another args --async

# Pipe example:
echo "foo" | example > bar.txt

# Redirects:
example < in.txt > out.txt
example 2>&1 1>/dev/null
example 1>&2 2>/dev/null

# And / Or:
foo || example
example && foo

# Another pipe example:
echo 'foo' |
  example sub |
  cat -
			`

func upstreamWithExamples() *cobra.Command {
	cmd := &cobra.Command{Use: "example", Short: "Short help", Example: upstreamExample}
	sub := &cobra.Command{Use: "sub", Short: "a sub command"}
	cmd.AddCommand(sub)
	sub.AddCommand(&cobra.Command{Use: "another", Short: "Another sub command"})
	cmd.Flags().String("name", "", "the name")
	cmd.Flags().StringP("surname", "s", "", "the surname")
	cmd.Flags().BoolP("async", "a", false, "async?")
	return cmd
}

func upstreamMultiline() *cobra.Command {
	cmd := &cobra.Command{Use: "multiline", Short: "Test multiline flag descriptions"}
	cmd.Flags().String("format", "table", `Pretty-print the output using a Go template or one of the following special values
'table':            Print output in table format with column headers (default)
'table TEMPLATE':   Print output in table format using the given Go template
'json':             Print in JSON format
'TEMPLATE':         Print output using the given Go template.
Refer to https://docs.docker.com/go/formatting/ for more information about formatting output with templates`)
	cmd.Flags().String("simple", "", "A simple single-line flag")
	return cmd
}

// printRun reports the parsed state so successful runs pin parse results.
func printRun(cmd *cobra.Command, args []string) error {
	out := cmd.OutOrStdout()
	_, _ = fmt.Fprintf(out, "ran %q args=%q\n", cmd.CommandPath(), args)
	cmd.Flags().Visit(func(f *pflag.Flag) {
		_, _ = fmt.Fprintf(out, "  --%s=%s (%s)\n", f.Name, f.Value.String(), f.Value.Type())
	})
	return nil
}

func appTree() *cobra.Command {
	root := &cobra.Command{
		Use:   "app",
		Short: "An example application",
		Long: "App is a demo CLI used to pin fang's help, error and version output.\n\n" +
			"It has persistent flags, aliases, hidden and deprecated commands, argument validators and flag groups.",
		Example: `app serve --addr=:9090 -c ./config.toml
app db migrate 42`,
	}
	root.PersistentFlags().StringP("config", "c", "", "config file path")
	root.PersistentFlags().CountP("verbose", "V", "increase verbosity (repeatable)")
	root.PersistentFlags().String("log-level", "info", "log level: debug, info, warn, error")

	serve := &cobra.Command{
		Use:     "serve [port]",
		Aliases: []string{"s", "run"},
		Short:   "start the HTTP server",
		Args:    cobra.RangeArgs(0, 1),
		Example: `app serve 8080 --tags a,b --timeout 1m30s`,
		RunE:    printRun,
	}
	serve.Flags().String("addr", ":8080", "listen address")
	serve.Flags().Duration("timeout", 30*time.Second, "request timeout")
	serve.Flags().Duration("grace", 0, "shutdown grace period")
	serve.Flags().StringSlice("tags", nil, "tags to attach")
	serve.Flags().StringSlice("hosts", []string{"a.example", "b.example"}, "allowed hosts")
	serve.Flags().IntSlice("ports", []int{80, 443}, "extra ports")
	serve.Flags().Uint("retries", 3, "number of retries")
	serve.Flags().Float64("ratio", 1.5, "sampling ratio")
	serve.Flags().Bool("tls", false, "enable TLS")
	serve.Flags().String("mode", "auto", "server mode")
	serve.Flags().Lookup("mode").NoOptDefVal = "fast"
	serve.Flags().StringToString("header", nil, "extra response headers")
	root.AddCommand(serve)

	db := &cobra.Command{Use: "db", Short: "database commands"}
	db.AddCommand(&cobra.Command{Use: "migrate <version>", Short: "migrate to a version", Args: cobra.ExactArgs(1), RunE: printRun})
	db.AddCommand(&cobra.Command{Use: "seed", Short: "seed data", Hidden: true, RunE: printRun})
	db.AddCommand(&cobra.Command{Use: "reset", Short: "reset the database", Deprecated: "use \"db migrate 0\" instead", RunE: printRun})
	root.AddCommand(db)

	root.AddCommand(&cobra.Command{Use: "secret", Short: "hidden command", Hidden: true, RunE: printRun})
	root.AddCommand(&cobra.Command{Use: "check <a> <b>...", Short: "needs at least two args", Args: cobra.MinimumNArgs(2), RunE: printRun})
	root.AddCommand(&cobra.Command{Use: "one [x]", Short: "accepts at most one arg", Args: cobra.MaximumNArgs(1), RunE: printRun})
	root.AddCommand(&cobra.Command{Use: "none", Short: "accepts no args", Args: cobra.NoArgs, RunE: printRun})
	root.AddCommand(&cobra.Command{
		Use: "pick [color]", Short: "pick a colour", ValidArgs: []string{"red", "green", "blue"},
		Args: cobra.MatchAll(cobra.OnlyValidArgs, cobra.MaximumNArgs(1)), RunE: printRun,
	})

	req := &cobra.Command{Use: "login", Short: "flags with requirements and groups", RunE: printRun}
	req.Flags().String("user", "", "user name")
	req.Flags().String("token", "", "API token")
	req.Flags().Bool("json", false, "JSON output")
	req.Flags().Bool("yaml", false, "YAML output")
	req.Flags().String("cert", "", "client certificate")
	req.Flags().String("key", "", "client key")
	_ = req.MarkFlagRequired("user")
	_ = req.MarkFlagRequired("token")
	req.MarkFlagsMutuallyExclusive("json", "yaml")
	req.MarkFlagsRequiredTogether("cert", "key")
	root.AddCommand(req)

	root.AddCommand(&cobra.Command{Use: "fail", Short: "returns a long non-usage error", RunE: func(*cobra.Command, []string) error {
		return errors.New("something went wrong while doing the thing that was requested; the remote server answered with status 503 and asked us to retry later")
	}})
	root.AddCommand(&cobra.Command{Use: "fail-multiline", Short: "returns a multi-line error", RunE: func(*cobra.Command, []string) error {
		return errors.New("error: first line\nsecond line of details\n\tindented third line")
	}})
	root.AddCommand(&cobra.Command{Use: "fail-usage", Short: "returns a user error that looks like a usage error", RunE: func(*cobra.Command, []string) error {
		return errors.New("invalid argument \"x\": must be a number")
	}})
	root.AddCommand(&cobra.Command{Use: "fail-empty", Short: "returns an empty error message", RunE: func(*cobra.Command, []string) error {
		return errors.New("")
	}})
	return root
}

func appScenario() scenario {
	h := "CLI-141,CLI-144,CLI-156,CLI-159,CLI-165,CLI-226"
	e := "CLI-191,CLI-192,CLI-193,CLI-194,CLI-195"
	return scenario{
		name: "app", desc: "larger tree: persistent flags, aliases, hidden/deprecated commands, validators, flag groups",
		mk: appTree, opts: []fang.Option{fang.WithVersion("v2.3.4"), fang.WithCommit("0123456789abcdef0123456789abcdef01234567")},
		color: 1, narrow: true,
		runs: []run{
			{name: "help", args: []string{"--help"}, ids: h},
			{name: "help-short-flag", extended: true, args: []string{"-h"}, ids: "CLI-229"},
			{name: "help-serve", args: []string{"serve", "--help"}, ids: h + ",CLI-162,CLI-163,CLI-228"},
			{name: "help-serve-alias", extended: true, args: []string{"s", "-h"}, ids: "CLI-220"},
			{name: "help-db", args: []string{"db", "--help"}, ids: "CLI-146,CLI-235"},
			{name: "db-no-args", extended: true, args: []string{"db"}, ids: "CLI-233", desc: "non-runnable command without args prints its help"},
			{name: "help-db-migrate", extended: true, args: []string{"db", "migrate", "--help"}, ids: "CLI-170"},
			{name: "help-cmd-db-migrate", extended: true, args: []string{"help", "db", "migrate"}, ids: "CLI-230", desc: "help subcommand"},
			{name: "help-cmd", extended: true, args: []string{"help"}, ids: "CLI-230"},
			{name: "help-cmd-unknown-topic", extended: true, args: []string{"help", "nope"}, ids: "CLI-230", desc: "unknown help topic"},
			{name: "help-login", extended: true, args: []string{"login", "--help"}, ids: "CLI-159"},
			{name: "help-pick-invalid-args", extended: true, args: []string{"pick", "purple", "--help"}, ids: "CLI-229", desc: "--help wins over positional validation"},
			{name: "help-secret", extended: true, args: []string{"secret", "--help"}, ids: "CLI-235"},
			{name: "help-completion", extended: true, args: []string{"completion", "--help"}, ids: "CLI-005,CLI-060,CLI-062"},
			{name: "help-completion-bash", extended: true, args: []string{"completion", "bash", "--help"}, ids: "CLI-005,CLI-062,CLI-065"},
			{name: "version", args: []string{"--version"}, ids: "CLI-021,CLI-023"},
			{name: "version-short", extended: true, args: []string{"-v"}, ids: "CLI-020"},
			{name: "version-on-subcommand", extended: true, args: []string{"serve", "--version"}, ids: "CLI-020", desc: "version flag exists on the root only"},
			{name: "run-serve", extended: true, args: []string{"-VV", "serve", "8080", "--tags", "a,b", "--tags", "c", "--timeout", "1m30s", "--mode", "--header", "k=v"}, ids: "CLI-221,CLI-222,CLI-223,CLI-225,CLI-227", desc: "--mode has NoOptDefVal"},
			{name: "run-serve-alias", extended: true, args: []string{"run", "--tls", "--ratio=0.25", "--", "--not-a-flag"}, ids: "CLI-220,CLI-224"},
			{name: "run-deprecated", extended: true, args: []string{"db", "reset"}, desc: "deprecated command still runs and prints a notice"},
			{name: "run-hidden", extended: true, args: []string{"secret"}, ids: "CLI-235"},
			{name: "err-unknown-flag", args: []string{"--nope"}, ids: e},
			{name: "err-unknown-shorthand", extended: true, args: []string{"-x"}, ids: e},
			{name: "err-unknown-shorthand-cluster", extended: true, args: []string{"-Vx"}, ids: e},
			{name: "err-needs-arg-long", extended: true, args: []string{"--config"}, ids: e},
			{name: "err-needs-arg-short", extended: true, args: []string{"-c"}, ids: e},
			{name: "err-invalid-duration", extended: true, args: []string{"serve", "--timeout", "soon"}, ids: e},
			{name: "err-invalid-uint", extended: true, args: []string{"serve", "--retries", "-1"}, ids: e},
			{name: "err-invalid-float", extended: true, args: []string{"serve", "--ratio", "abc"}, ids: e},
			{name: "err-invalid-bool", extended: true, args: []string{"serve", "--tls=maybe"}, ids: e},
			{name: "err-invalid-intslice", extended: true, args: []string{"serve", "--ports", "1,x"}, ids: e},
			{name: "err-unknown-command-suggest", args: []string{"sevre"}, ids: e + ",CLI-198"},
			{name: "err-unknown-command-prefix", extended: true, args: []string{"pi"}, ids: e + ",CLI-198"},
			{name: "err-unknown-command-nosuggest", extended: true, args: []string{"zzz"}, ids: e + ",CLI-197"},
			{name: "err-unknown-subcommand", extended: true, args: []string{"db", "nope"}, ids: e + ",CLI-197,CLI-233"},
			{name: "err-exact-args", extended: true, args: []string{"db", "migrate"}, ids: e + ",CLI-232"},
			{name: "err-exact-args-too-many", extended: true, args: []string{"db", "migrate", "1", "2"}, ids: e + ",CLI-232"},
			{name: "err-min-args", extended: true, args: []string{"check", "a"}, ids: e + ",CLI-232"},
			{name: "err-max-args", extended: true, args: []string{"one", "a", "b"}, ids: e + ",CLI-232"},
			{name: "err-range-args", extended: true, args: []string{"serve", "1", "2"}, ids: e + ",CLI-232"},
			{name: "err-no-args", extended: true, args: []string{"none", "x"}, ids: e + ",CLI-232"},
			{name: "err-only-valid-args", extended: true, args: []string{"pick", "purple"}, ids: e + ",CLI-232"},
			{name: "err-required-flags", args: []string{"login"}, ids: e + ",CLI-234"},
			{name: "err-mutually-exclusive", extended: true, args: []string{"login", "--user", "u", "--token", "t", "--json", "--yaml"}, ids: e},
			{name: "err-required-together", extended: true, args: []string{"login", "--user", "u", "--token", "t", "--cert", "c.pem"}, ids: e},
			{name: "err-runtime-long", args: []string{"fail"}, ids: "CLI-007,CLI-191,CLI-192", desc: "non-usage error: no Try --help hint"},
			{name: "err-runtime-multiline", args: []string{"fail-multiline"}, ids: "CLI-120,CLI-121,CLI-191"},
			{name: "err-runtime-usage-prefix", extended: true, args: []string{"fail-usage"}, ids: "CLI-193,CLI-194", desc: "user error matched by the usage prefix fallback"},
			{name: "err-runtime-empty", extended: true, args: []string{"fail-empty"}, ids: "CLI-191"},
		},
	}
}

func examplesScenario() scenario {
	return scenario{
		name: "examples_edge", desc: "example tokenizer edge cases: root alias, redirects, quotes, blank lines, continuation, truncation",
		ids: "CLI-151,CLI-152,CLI-153,CLI-154,CLI-155", color: 2, narrow: true,
		mk: func() *cobra.Command {
			c := &cobra.Command{
				Use:     "ex",
				Aliases: []string{"exx"},
				Short:   "Examples edge cases",
				Example: `

  exx run   --flag=value    'single quoted words here'   -q
ex run nested deep --k="v w" > out.log 2>> err.log &> all.log
A=1 B="two words" C='x' ex run
ex run \
  --continued
ex run | grep x || true && echo done - &
ex this-is-a-very-long-line-that-will-certainly-be-truncated-at-narrow-widths --and-more-flags=yes

# comment with  two  spaces
#not-a-comment-without-space
ex   unknown   tokens   collapsed

`,
				Run: func(*cobra.Command, []string) {},
			}
			r := &cobra.Command{Use: "run", Short: "run things", Aliases: []string{"r"}, Run: func(*cobra.Command, []string) {}}
			r.AddCommand(&cobra.Command{Use: "nested", Short: "nested", Run: func(*cobra.Command, []string) {}})
			c.AddCommand(r)
			c.Flags().BoolP("quiet", "q", false, "quiet")
			return c
		},
		runs: []run{{name: "help", args: []string{"--help"}}, {name: "help-run", args: []string{"run", "--help"}}},
	}
}

func sectionsScenario() scenario {
	return scenario{
		name: "sections_edge", desc: "help sections: items only, text only, empty (skipped), long item names widen the shared column, per-command sections",
		ids: "CLI-141,CLI-165,CLI-168,CLI-169", color: 1,
		mk: func() *cobra.Command {
			c := &cobra.Command{Use: "sect", Short: "Sections", Run: func(*cobra.Command, []string) {}}
			c.Flags().String("out", "-", "output file")
			c.AddCommand(&cobra.Command{Use: "sub", Short: "sub command", Run: func(*cobra.Command, []string) {}})
			return c
		},
		opts: []fang.Option{fang.WithHelpSections(func(c *cobra.Command) []fang.HelpSection {
			if c.Name() == "sub" {
				return []fang.HelpSection{{Title: "sub notes", Text: "Only shown for sub."}}
			}
			return []fang.HelpSection{
				{Title: "empty section"},
				{Title: "environment variables", Items: []fang.HelpItem{
					{Name: "SECT_A_VERY_LONG_ENVIRONMENT_VARIABLE_NAME", Description: "widens every table"},
					{Name: "SECT_B", Description: "lowercase first word"},
				}},
				{Title: "learn more", Text: "Read the docs at https://example.com/docs for details about this command, which wraps at the width."},
				{Title: "exit codes", Items: []fang.HelpItem{{Name: "0", Description: "success"}, {Name: "1", Description: ""}}, Text: "Other codes are reserved."},
			}
		})},
		runs: []run{{name: "help", args: []string{"--help"}}, {name: "help-sub", args: []string{"sub", "--help"}}},
	}
}

func groupsScenario() scenario {
	return scenario{
		name: "groups_edge", desc: "groups: empty group skipped, hidden-only group skipped, help/completion moved into a group, ungrouped default group",
		ids: "CLI-158,CLI-236", color: 1,
		mk: func() *cobra.Command {
			c := &cobra.Command{Use: "grp", Short: "Groups"}
			c.AddGroup(&cobra.Group{ID: "core", Title: "Core commands"}, &cobra.Group{ID: "empty", Title: "Empty group"},
				&cobra.Group{ID: "hidden", Title: "Hidden only"}, &cobra.Group{ID: "misc", Title: "misc"})
			c.AddCommand(&cobra.Command{Use: "zeta", Short: "last alphabetically", GroupID: "core", Run: func(*cobra.Command, []string) {}})
			c.AddCommand(&cobra.Command{Use: "alpha", Short: "first alphabetically", GroupID: "core", Run: func(*cobra.Command, []string) {}})
			c.AddCommand(&cobra.Command{Use: "ghost", Short: "hidden", GroupID: "hidden", Hidden: true, Run: func(*cobra.Command, []string) {}})
			c.AddCommand(&cobra.Command{Use: "plain", Short: "no group", Run: func(*cobra.Command, []string) {}})
			c.SetHelpCommandGroupID("misc")
			c.SetCompletionCommandGroupID("misc")
			return c
		},
		runs: []run{{name: "help", args: []string{"--help"}}},
	}
}
