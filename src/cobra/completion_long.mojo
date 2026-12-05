"""GENERATED FILE - do not edit by hand.

Long texts of the default completion subcommands (COB-263).
Regenerate with `python3 scripts/gen_cobra_completion_long.py`."""


def completion_long(shell: String, program: String) -> String:
    if shell == "bash":
        return String(
            "Generate the autocompletion script for the bash shell.\n\nThis script"
            " depends on the 'bash-completion' package.\nIf it is not installed"
            " already, you can install it via your OS's package manager.\n\nTo load"
            " completions in your current shell session:\n\n\tsource <(\x01N completion"
            " bash)\n\nTo load completions for every new session, execute once:\n\n####"
            " Linux:\n\n\t\x01N completion bash > /etc/bash_completion.d/\x01N\n\n####"
            " macOS:\n\n\t\x01N completion bash > $(brew"
            " --prefix)/etc/bash_completion.d/\x01N\n\nYou will need to start a new"
            " shell for this setup to take effect.\n"
        ).replace("\x01N", program)
    if shell == "zsh":
        return String(
            "Generate the autocompletion script for the zsh shell.\n\nIf shell"
            " completion is not already enabled in your environment you will need\nto"
            ' enable it.  You can execute the following once:\n\n\techo "autoload -U'
            ' compinit; compinit" >> ~/.zshrc\n\nTo load completions in your current'
            " shell session:\n\n\tsource <(\x01N completion zsh)\n\nTo load completions"
            " for every new session, execute once:\n\n#### Linux:\n\n\t\x01N completion"
            ' zsh > "${fpath[1]}/_\x01N"\n\n#### macOS:\n\n\t\x01N completion zsh >'
            " $(brew --prefix)/share/zsh/site-functions/_\x01N\n\nYou will need to"
            " start a new shell for this setup to take effect.\n"
        ).replace("\x01N", program)
    if shell == "fish":
        return String(
            "Generate the autocompletion script for the fish shell.\n\nTo load"
            " completions in your current shell session:\n\n\t\x01N completion fish |"
            " source\n\nTo load completions for every new session, execute"
            " once:\n\n\t\x01N completion fish >"
            " ~/.config/fish/completions/\x01N.fish\n\nYou will need to start a new"
            " shell for this setup to take effect.\n"
        ).replace("\x01N", program)
    if shell == "powershell":
        return String(
            "Generate the autocompletion script for powershell.\n\nTo load completions"
            " in your current shell session:\n\n\t\x01N completion powershell |"
            " Out-String | Invoke-Expression\n\nTo load completions for every new"
            " session, add the output of the above command\nto your powershell"
            " profile.\n"
        ).replace("\x01N", program)
    return String()
