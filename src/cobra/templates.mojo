"""Default cobra templates (COB-178), verbatim from command.go."""


def usage_template() -> String:
    return (
        "Usage:{{if .Runnable}}\n  {{.UseLine}}{{end}}{{if .HasAvailableSubCommands}}\n"
        "  {{.CommandPath}} [command]{{end}}{{if gt (len .Aliases) 0}}\n\nAliases:\n "
        " {{.NameAndAliases}}{{end}}{{if"
        " .HasExample}}\n\nExamples:\n{{.Example}}{{end}}{{if"
        " .HasAvailableSubCommands}}{{$cmds := .Commands}}{{if eq (len .Groups)"
        " 0}}\n\nAvailable Commands:{{range $cmds}}{{if (or .IsAvailableCommand (eq"
        ' .Name "help"))}}\n  {{rpad .Name .NamePadding }}'
        " {{.Short}}{{end}}{{end}}{{else}}{{range $group :="
        " .Groups}}\n\n{{.Title}}{{range $cmds}}{{if (and (eq .GroupID $group.ID) (or"
        ' .IsAvailableCommand (eq .Name "help")))}}\n  {{rpad .Name .NamePadding }}'
        " {{.Short}}{{end}}{{end}}{{end}}{{if not"
        " .AllChildCommandsHaveGroup}}\n\nAdditional Commands:{{range $cmds}}{{if (and"
        ' (eq .GroupID "") (or .IsAvailableCommand (eq .Name "help")))}}\n  {{rpad'
        " .Name .NamePadding }} {{.Short}}{{end}}{{end}}{{end}}{{end}}{{end}}{{if"
        " .HasAvailableLocalFlags}}\n\nFlags:\n{{.LocalFlags.FlagUsages |"
        " trimTrailingWhitespaces}}{{end}}{{if .HasAvailableInheritedFlags}}\n\nGlobal"
        " Flags:\n{{.InheritedFlags.FlagUsages | trimTrailingWhitespaces}}{{end}}{{if"
        " .HasHelpSubCommands}}\n\nAdditional help topics:{{range .Commands}}{{if"
        " .IsAdditionalHelpTopicCommand}}\n  {{rpad .CommandPath .CommandPathPadding}}"
        " {{.Short}}{{end}}{{end}}{{end}}{{if .HasAvailableSubCommands}}\n\nUse"
        ' "{{.CommandPath}} [command] --help" for more information about a'
        " command.{{end}}"
    )


def help_template() -> String:
    return (
        "{{with (or .Long .Short)}}{{. | trimTrailingWhitespaces}}\n\n{{end}}{{if or"
        " .Runnable .HasSubCommands}}{{.UsageString}}{{end}}"
    )


def version_template() -> String:
    return (
        '{{with .DisplayName}}{{printf "%s " .}}{{end}}{{printf "version %s"'
        " .Version}}\n"
    )
