"""GENERATED FILE - do not edit by hand.

Completion script templates (cobra adbc881, COB-340..COB-348), derived
from tests/goldens/cobra/scripts. Markers: \\x01R raw name, \\x01I ident,
\\x01U upper ident, \\x01H header-padded name, \\x01C the compcmd.

The scripts are adapted from spf13/cobra's completion templates
(Copyright 2013-2023 The Cobra Authors), licensed under the Apache
License, Version 2.0 (CLI-064); see LICENSE and README.md.
Regenerate with `python3 scripts/gen_cobra_scripts.py`."""


def bash_v2_template() -> String:
    return (
        "# bash completion V2 for \x01H -*- shell-script -*-\n\n__\x01R_debug()\n{\n   "
        ' if [[ -n ${BASH_COMP_DEBUG_FILE-} ]]; then\n        echo "$*" >>'
        ' "${BASH_COMP_DEBUG_FILE}"\n    fi\n}\n\n# Macs have bash3 for which the'
        " bash-completion package doesn't include\n# _init_completion. This is a"
        " minimal version of that function.\n__\x01R_init_completion()\n{\n   "
        ' COMPREPLY=()\n    _get_comp_words_by_ref "$@" cur prev words cword\n}\n\n#'
        " This function calls the \x01R program to obtain the completion\n# results and"
        " the directive.  It fills the 'out' and 'directive'"
        " vars.\n__\x01R_get_completion_results() {\n    local requestComp lastParam"
        " lastChar args\n\n    # Prepare the command to request completions for the"
        " program.\n    # Calling ${words[0]} instead of directly \x01R allows handling"
        ' aliases\n    args=("${words[@]:1}")\n    requestComp="${words[0]} \x01C'
        ' ${args[*]}"\n\n    lastParam=${words[$((${#words[@]}-1))]}\n   '
        ' lastChar=${lastParam:$((${#lastParam}-1)):1}\n    __\x01R_debug "lastParam'
        ' ${lastParam}, lastChar ${lastChar}"\n\n    if [[ -z ${cur} && ${lastChar} !='
        " = ]]; then\n        # If the last parameter is complete (there is a space"
        " following it)\n        # We add an extra empty parameter so we can indicate"
        ' this to the go method.\n        __\x01R_debug "Adding extra empty'
        ' parameter"\n        requestComp="${requestComp} \'\'"\n    fi\n\n    # When'
        " completing a flag with an = (e.g., \x01R -n=<TAB>)\n    # bash focuses on the"
        " part after the =, so we need to remove\n    # the flag part from $cur\n    if"
        ' [[ ${cur} == -*=* ]]; then\n        cur="${cur#*=}"\n    fi\n\n   '
        ' __\x01R_debug "Calling ${requestComp}"\n    # Use eval to handle any'
        ' environment variables and such\n    out=$(eval "${requestComp}"'
        " 2>/dev/null)\n\n    # Extract the directive integer at the very end of the"
        " output following a colon (:)\n    directive=${out##*:}\n    # Remove the"
        ' directive\n    out=${out%:*}\n    if [[ ${directive} == "${out}" ]]; then\n  '
        "      # There is not directive specified\n        directive=0\n    fi\n   "
        ' __\x01R_debug "The completion directive is: ${directive}"\n    __\x01R_debug'
        ' "The completions are: ${out}"\n}\n\n__\x01R_process_completion_results() {\n '
        "   local shellCompDirectiveError=1\n    local shellCompDirectiveNoSpace=2\n   "
        " local shellCompDirectiveNoFileComp=4\n    local"
        " shellCompDirectiveFilterFileExt=8\n    local"
        " shellCompDirectiveFilterDirs=16\n    local shellCompDirectiveKeepOrder=32\n\n"
        "    if (((directive & shellCompDirectiveError) != 0)); then\n        # Error"
        ' code.  No completion.\n        __\x01R_debug "Received error from custom'
        ' completion go code"\n        return\n    else\n        if (((directive &'
        " shellCompDirectiveNoSpace) != 0)); then\n            if [[ $(type -t compopt)"
        ' == builtin ]]; then\n                __\x01R_debug "Activating no space"\n   '
        "             compopt -o nospace\n            else\n               "
        ' __\x01R_debug "No space directive not supported in this version of bash"\n   '
        "         fi\n        fi\n        if (((directive &"
        " shellCompDirectiveKeepOrder) != 0)); then\n            if [[ $(type -t"
        " compopt) == builtin ]]; then\n                # no sort isn't supported for"
        " bash less than < 4.4\n                if [[ ${BASH_VERSINFO[0]} -lt 4 || ("
        " ${BASH_VERSINFO[0]} -eq 4 && ${BASH_VERSINFO[1]} -lt 4 ) ]]; then\n          "
        '          __\x01R_debug "No sort directive not supported in this version of'
        ' bash"\n                else\n                    __\x01R_debug "Activating'
        ' keep order"\n                    compopt -o nosort\n                fi\n     '
        '       else\n                __\x01R_debug "No sort directive not supported in'
        ' this version of bash"\n            fi\n        fi\n        if (((directive &'
        " shellCompDirectiveNoFileComp) != 0)); then\n            if [[ $(type -t"
        ' compopt) == builtin ]]; then\n                __\x01R_debug "Activating no'
        ' file completion"\n                compopt +o default\n            else\n     '
        '           __\x01R_debug "No file completion directive not supported in this'
        ' version of bash"\n            fi\n        fi\n    fi\n\n    # Separate'
        " activeHelp from normal completions\n    local completions=()\n    local"
        " activeHelp=()\n    __\x01R_extract_activeHelp\n\n    if (((directive &"
        " shellCompDirectiveFilterFileExt) != 0)); then\n        # File extension"
        ' filtering\n        local fullFilter="" filter filteringCmd\n\n        # Do'
        " not use quotes around the $completions variable or else newline\n        #"
        " characters will be kept.\n        for filter in ${completions[*]}; do\n      "
        '      fullFilter+="$filter|"\n        done\n\n        filteringCmd="_filedir'
        ' $fullFilter"\n        __\x01R_debug "File filtering command: $filteringCmd"\n'
        "        $filteringCmd\n    elif (((directive & shellCompDirectiveFilterDirs)"
        " != 0)); then\n        # File completion for directories only\n\n        local"
        " subdir\n        subdir=${completions[0]}\n        if [[ -n $subdir ]]; then\n"
        '            __\x01R_debug "Listing directories in $subdir"\n            pushd'
        ' "$subdir" >/dev/null 2>&1 && _filedir -d && popd >/dev/null 2>&1 || return\n '
        '       else\n            __\x01R_debug "Listing directories in ."\n           '
        " _filedir -d\n        fi\n    else\n        __\x01R_handle_completion_types\n "
        '   fi\n\n    __\x01R_handle_special_char "$cur" :\n   '
        ' __\x01R_handle_special_char "$cur" =\n\n    # Print the activeHelp statements'
        " before we finish\n   "
        " __\x01R_handle_activeHelp\n}\n\n__\x01R_handle_activeHelp() {\n    # Print"
        " the activeHelp statements\n    if ((${#activeHelp[*]} != 0)); then\n       "
        " if [ -z $COMP_TYPE ]; then\n            # Bash v3 does not set the COMP_TYPE"
        ' variable.\n            printf "\\n";\n            printf "%s\\n"'
        ' "${activeHelp[@]}"\n            printf "\\n"\n           '
        " __\x01R_reprint_commandLine\n            return\n        fi\n\n        # Only"
        " print ActiveHelp on the second TAB press\n        if [ $COMP_TYPE -eq 63 ];"
        ' then\n            printf "\\n"\n            printf "%s\\n"'
        ' "${activeHelp[@]}"\n\n            if ((${#COMPREPLY[*]} == 0)); then\n       '
        "         # When there are no completion choices from the program, file"
        " completion\n                # may kick in if the program has not disabled it;"
        " in such a case, we want\n                # to know if any files will match"
        " what the user typed, so that we know if\n                # there will be"
        " completions presented, so that we know how to handle ActiveHelp.\n           "
        "     # To find out, we actually trigger the file completion ourselves;\n      "
        "          # the call to _filedir will fill COMPREPLY if files match.\n        "
        "        if (((directive & shellCompDirectiveNoFileComp) == 0)); then\n        "
        '            __\x01R_debug "Listing files"\n                    _filedir\n     '
        "           fi\n            fi\n\n            if ((${#COMPREPLY[*]} != 0));"
        " then\n                # If there are completion choices to be shown, print a"
        " delimiter.\n                # Re-printing the command-line will automatically"
        " be done\n                # by the shell when it prints the completion"
        ' choices.\n                printf -- "--"\n            else\n                #'
        " When there are no completion choices at all, we need\n                # to"
        " re-print the command-line since the shell will\n                # not be"
        " doing it itself.\n                __\x01R_reprint_commandLine\n           "
        " fi\n        elif [ $COMP_TYPE -eq 37 ] || [ $COMP_TYPE -eq 42 ]; then\n      "
        "      # For completion type: menu-complete/menu-complete-backward and"
        " insert-completions\n            # the completions are immediately inserted"
        " into the command-line, so we first\n            # print the activeHelp"
        " message and reprint the command-line since the shell won't.\n           "
        ' printf "\\n"\n            printf "%s\\n" "${activeHelp[@]}"\n\n           '
        " __\x01R_reprint_commandLine\n        fi\n   "
        " fi\n}\n\n__\x01R_reprint_commandLine() {\n    # The prompt format is only"
        " available from bash 4.4.\n    # We test if it is available before using it.\n"
        '    if (x=${PS1@P}) 2> /dev/null; then\n        printf "%s"'
        ' "${PS1@P}${COMP_LINE[@]}"\n    else\n        # Can\'t print the prompt.  Just'
        " print the\n        # text the user had typed, it is workable enough.\n       "
        ' printf "%s" "${COMP_LINE[@]}"\n    fi\n}\n\n# Separate activeHelp lines from'
        " real completions.\n# Fills the $activeHelp and $completions"
        " arrays.\n__\x01R_extract_activeHelp() {\n    local"
        ' activeHelpMarker="_activeHelp_ "\n    local endIndex=${#activeHelpMarker}\n\n'
        "    while IFS='' read -r comp; do\n        [[ -z $comp ]] && continue\n\n   "
        "     if [[ ${comp:0:endIndex} == $activeHelpMarker ]]; then\n           "
        ' comp=${comp:endIndex}\n            __\x01R_debug "ActiveHelp found: $comp"\n '
        '           if [[ -n $comp ]]; then\n                activeHelp+=("$comp")\n   '
        "         fi\n        else\n            # Not an activeHelp line but a normal"
        ' completion\n            completions+=("$comp")\n        fi\n    done'
        ' <<<"${out}"\n}\n\n__\x01R_handle_completion_types() {\n    __\x01R_debug'
        ' "__\x01R_handle_completion_types: COMP_TYPE is $COMP_TYPE"\n\n    case'
        " $COMP_TYPE in\n    37|42)\n        # Type:"
        " menu-complete/menu-complete-backward and insert-completions\n        # If the"
        " user requested inserting one completion at a time, or all\n        #"
        " completions at once on the command-line we must remove the descriptions.\n   "
        "     # https://github.com/spf13/cobra/issues/1508\n\n        # If there are no"
        " completions, we don't need to do anything\n        (( ${#completions[@]} =="
        " 0 )) && return 0\n\n        local tab=$'\\t'\n\n        # Strip any"
        " description and escape the completion to handled special characters\n       "
        " IFS=$'\\n' read -ra completions -d '' < <(printf \"%q\\n\""
        ' "${completions[@]%%$tab*}")\n\n        # Only consider the completions that'
        " match\n        IFS=$'\\n' read -ra COMPREPLY -d '' < <(IFS=$'\\n';"
        ' compgen -W "${completions[*]}" -- "${cur}")\n\n        # compgen looses the'
        " escaping so we need to escape all completions again since they will\n       "
        " # all be inserted on the command-line.\n        IFS=$'\\n' read -ra"
        ' COMPREPLY -d \'\' < <(printf "%q\\n" "${COMPREPLY[@]}")\n        ;;\n\n   '
        " *)\n        # Type: complete (normal completion)\n       "
        " __\x01R_handle_standard_completion_case\n        ;;\n   "
        " esac\n}\n\n__\x01R_handle_standard_completion_case() {\n    local"
        " tab=$'\\t'\n\n    # If there are no completions, we don't need to do"
        " anything\n    (( ${#completions[@]} == 0 )) && return 0\n\n    # Short"
        " circuit to optimize if we don't have descriptions\n    if [["
        ' "${completions[*]}" != *$tab* ]]; then\n        # First, escape the'
        " completions to handle special characters\n        IFS=$'\\n' read -ra"
        ' completions -d \'\' < <(printf "%q\\n" "${completions[@]}")\n        # Only'
        " consider the completions that match what the user typed\n        IFS=$'\\n'"
        " read -ra COMPREPLY -d '' < <(IFS=$'\\n'; compgen -W \"${completions[*]}\""
        ' -- "${cur}")\n\n        # compgen looses the escaping so, if there is only a'
        " single completion, we need to\n        # escape it again because it will be"
        " inserted on the command-line.  If there are multiple\n        # completions,"
        " we don't want to escape them because they will be printed in a list\n       "
        " # and we don't want to show escape characters in that list.\n        if (("
        ' ${#COMPREPLY[@]} == 1 )); then\n            COMPREPLY[0]=$(printf "%q"'
        ' "${COMPREPLY[0]}")\n        fi\n        return 0\n    fi\n\n    local'
        " longest=0\n    local compline\n    # Look for the longest completion so that"
        ' we can format things nicely\n    for compline in "${completions[@]}"; do\n   '
        "     [[ -z $compline ]] && continue\n\n        # Before checking if the"
        " completion matches what the user typed,\n        # we need to strip any"
        " description and escape the completion to handle special\n        # characters"
        " because those escape characters are part of what the user typed.\n        #"
        ' Don\'t call "printf" in a sub-shell because it will be much slower\n        #'
        ' since we are in a loop.\n        printf -v comp "%q" "${compline%%$tab*}"'
        ' &>/dev/null || comp=$(printf "%q" "${compline%%$tab*}")\n\n        # Only'
        ' consider the completions that match\n        [[ $comp == "$cur"* ]] ||'
        " continue\n\n        # The completions matches.  Add it to the list of full"
        " completions including\n        # its description.  We don't escape the"
        " completion because it may get printed\n        # in a list if there are more"
        " than one and we don't want show escape characters\n        # in that list.\n"
        '        COMPREPLY+=("$compline")\n\n        # Strip any description before'
        " checking the length, and again, don't escape\n        # the completion"
        " because this length is only used when printing the completions\n        # in"
        " a list and we don't want show escape characters in that list.\n       "
        " comp=${compline%%$tab*}\n        if ((${#comp}>longest)); then\n           "
        " longest=${#comp}\n        fi\n    done\n\n    # If there is a single"
        " completion left, remove the description text and escape any special"
        " characters\n    if ((${#COMPREPLY[*]} == 1)); then\n        __\x01R_debug"
        ' "COMPREPLY[0]: ${COMPREPLY[0]}"\n        COMPREPLY[0]=$(printf "%q"'
        ' "${COMPREPLY[0]%%$tab*}")\n        __\x01R_debug "Removed description from'
        ' single completion, which is now: ${COMPREPLY[0]}"\n    else\n        # Format'
        " the descriptions\n        __\x01R_format_comp_descriptions $longest\n   "
        ' fi\n}\n\n__\x01R_handle_special_char()\n{\n    local comp="$1"\n    local'
        ' char=$2\n    if [[ "$comp" == *${char}* && "$COMP_WORDBREAKS" == *${char}*'
        ' ]]; then\n        local word=${comp%"${comp##*${char}}"}\n        local'
        " idx=${#COMPREPLY[*]}\n        while ((--idx >= 0)); do\n           "
        ' COMPREPLY[idx]=${COMPREPLY[idx]#"$word"}\n        done\n   '
        " fi\n}\n\n__\x01R_format_comp_descriptions()\n{\n    local tab=$'\\t'\n   "
        " local comp desc maxdesclength\n    local longest=$1\n\n    local i ci\n   "
        " for ci in ${!COMPREPLY[*]}; do\n        comp=${COMPREPLY[ci]}\n        #"
        " Properly format the description string which follows a tab character if there"
        ' is one\n        if [[ "$comp" == *$tab* ]]; then\n            __\x01R_debug'
        ' "Original comp: $comp"\n            desc=${comp#*$tab}\n           '
        " comp=${comp%%$tab*}\n\n            # $COLUMNS stores the current shell"
        " width.\n            # Remove an extra 4 because we add 2 spaces and 2"
        " parentheses.\n            maxdesclength=$(( COLUMNS - longest - 4 ))\n\n     "
        "       # Make sure we can fit a description of at least 8 characters\n        "
        "    # if we are to align the descriptions.\n            if ((maxdesclength >"
        " 8)); then\n                # Add the proper number of spaces to align the"
        " descriptions\n                for ((i = ${#comp} ; i < longest ; i++)); do\n "
        '                   comp+=" "\n                done\n            else\n        '
        "        # Don't pad the descriptions so we can fit more text after the"
        " completion\n                maxdesclength=$(( COLUMNS - ${#comp} - 4 ))\n    "
        "        fi\n\n            # If there is enough space for any description"
        " text,\n            # truncate the descriptions that are too long for the"
        " shell width\n            if ((maxdesclength > 0)); then\n                if"
        " ((${#desc} > maxdesclength)); then\n                    desc=${desc:0:$(("
        ' maxdesclength - 1 ))}\n                    desc+="…"\n                fi\n   '
        '             comp+="  ($desc)"\n            fi\n           '
        ' COMPREPLY[ci]=$comp\n            __\x01R_debug "Final comp: $comp"\n       '
        " fi\n    done\n}\n\n__start_\x01R()\n{\n    local cur prev words cword"
        " split\n\n    COMPREPLY=()\n\n    # Call _init_completion from the"
        " bash-completion package\n    # to prepare the arguments properly\n    if"
        " declare -F _init_completion >/dev/null 2>&1; then\n        _init_completion"
        " -n =: || return\n    else\n        __\x01R_init_completion -n =: || return\n "
        '   fi\n\n    __\x01R_debug\n    __\x01R_debug "========= starting completion'
        ' logic =========="\n    __\x01R_debug "cur is ${cur}, words[*] is ${words[*]},'
        ' #words[@] is ${#words[@]}, cword is $cword"\n\n    # The user could have'
        " moved the cursor backwards on the command-line.\n    # We need to trigger"
        " completion from the $cword location, so we need\n    # to truncate the"
        " command-line ($words) up to the $cword location.\n   "
        ' words=("${words[@]:0:$cword+1}")\n    __\x01R_debug "Truncated words[*]:'
        ' ${words[*]},"\n\n    local out directive\n   '
        " __\x01R_get_completion_results\n   "
        ' __\x01R_process_completion_results\n}\n\nif [[ $(type -t compopt) = "builtin"'
        " ]]; then\n    complete -o default -F __start_\x01R \x01R\nelse\n    complete"
        " -o default -o nospace -F __start_\x01R \x01R\nfi\n\n# ex: ts=4 sw=4 et"
        " filetype=sh\n"
    )


def zsh_template() -> String:
    return (
        "#compdef \x01R\ncompdef _\x01R \x01R\n\n# zsh completion for \x01H -*-"
        " shell-script -*-\n\n__\x01R_debug()\n{\n    local"
        ' file="$BASH_COMP_DEBUG_FILE"\n    if [[ -n ${file} ]]; then\n        echo'
        ' "$*" >> "${file}"\n    fi\n}\n\n_\x01R()\n{\n    local'
        " shellCompDirectiveError=1\n    local shellCompDirectiveNoSpace=2\n    local"
        " shellCompDirectiveNoFileComp=4\n    local shellCompDirectiveFilterFileExt=8\n"
        "    local shellCompDirectiveFilterDirs=16\n    local"
        " shellCompDirectiveKeepOrder=32\n\n    local lastParam lastChar flagPrefix"
        " requestComp out directive comp lastComp noSpace keepOrder\n    local -a"
        ' completions\n\n    __\x01R_debug "\\n========= starting completion logic'
        ' =========="\n    __\x01R_debug "CURRENT: ${CURRENT}, words[*]:'
        ' ${words[*]}"\n\n    # The user could have moved the cursor backwards on the'
        " command-line.\n    # We need to trigger completion from the $CURRENT"
        " location, so we need\n    # to truncate the command-line ($words) up to the"
        " $CURRENT location.\n    # (We cannot use $CURSOR as its value does not work"
        ' when a command is an alias.)\n    words=("${=words[1,CURRENT]}")\n   '
        ' __\x01R_debug "Truncated words[*]: ${words[*]},"\n\n   '
        " lastParam=${words[-1]}\n    lastChar=${lastParam[-1]}\n    __\x01R_debug"
        ' "lastParam: ${lastParam}, lastChar: ${lastChar}"\n\n    # For zsh, when'
        " completing a flag with an = (e.g., \x01R -n=<TAB>)\n    # completions must be"
        " prefixed with the flag\n    setopt local_options BASH_REMATCH\n    if [["
        " \"${lastParam}\" =~ '-.*=' ]]; then\n        # We are dealing with a flag"
        ' with an =\n        flagPrefix="-P ${BASH_REMATCH}"\n    fi\n\n    # Prepare'
        ' the command to obtain completions\n    requestComp="${words[1]} \x01C'
        ' ${words[2,-1]}"\n    if [ "${lastChar}" = "" ]; then\n        # If the last'
        " parameter is complete (there is a space following it)\n        # We add an"
        " extra empty parameter so we can indicate this to the go completion code.\n   "
        '     __\x01R_debug "Adding extra empty parameter"\n       '
        ' requestComp="${requestComp} \\"\\""\n    fi\n\n    __\x01R_debug "About to'
        ' call: eval ${requestComp}"\n\n    # Use eval to handle any environment'
        " variables and such\n    out=$(eval ${requestComp} 2>/dev/null)\n   "
        ' __\x01R_debug "completion output: ${out}"\n\n    # Extract the directive'
        " integer following a : from the last line\n    local lastLine\n    while"
        " IFS='\\n' read -r line; do\n        lastLine=${line}\n    done < <(printf"
        ' "%s\\n" "${out[@]}")\n    __\x01R_debug "last line: ${lastLine}"\n\n    if ['
        ' "${lastLine[1]}" = : ]; then\n        directive=${lastLine[2,-1]}\n        #'
        " Remove the directive including the : and the newline\n        local suffix\n "
        "       (( suffix=${#lastLine}+2))\n        out=${out[1,-$suffix]}\n    else\n "
        "       # There is no directive specified.  Leave $out as is.\n       "
        ' __\x01R_debug "No directive found.  Setting do default"\n       '
        ' directive=0\n    fi\n\n    __\x01R_debug "directive: ${directive}"\n   '
        ' __\x01R_debug "completions: ${out}"\n    __\x01R_debug "flagPrefix:'
        ' ${flagPrefix}"\n\n    if [ $((directive & shellCompDirectiveError)) -ne 0 ];'
        ' then\n        __\x01R_debug "Completion received error. Ignoring'
        ' completions."\n        return\n    fi\n\n    local'
        ' activeHelpMarker="_activeHelp_ "\n    local endIndex=${#activeHelpMarker}\n  '
        "  local startIndex=$((${#activeHelpMarker}+1))\n    local hasActiveHelp=0\n   "
        " while IFS='\\n' read -r comp; do\n        # Check if this is an activeHelp"
        " statement (i.e., prefixed with $activeHelpMarker)\n        if ["
        ' "${comp[1,$endIndex]}" = "$activeHelpMarker" ];then\n           '
        ' __\x01R_debug "ActiveHelp found: $comp"\n           '
        ' comp="${comp[$startIndex,-1]}"\n            if [ -n "$comp" ]; then\n        '
        '        compadd -x "${comp}"\n                __\x01R_debug "ActiveHelp will'
        ' need delimiter"\n                hasActiveHelp=1\n            fi\n\n         '
        '   continue\n        fi\n\n        if [ -n "$comp" ]; then\n            # If'
        " requested, completions are returned with a description.\n            # The"
        " description is preceded by a TAB character.\n            # For zsh's"
        " _describe, we need to use a : instead of a TAB.\n            # We first need"
        " to escape any : as part of the completion itself.\n           "
        " comp=${comp//:/\\\\:}\n\n            local tab=\"$(printf '\\t')\"\n         "
        '   comp=${comp//$tab/:}\n\n            __\x01R_debug "Adding completion:'
        ' ${comp}"\n            completions+=${comp}\n            lastComp=$comp\n     '
        '   fi\n    done < <(printf "%s\\n" "${out[@]}")\n\n    # Add a delimiter after'
        " the activeHelp statements, but only if:\n    # - there are completions"
        " following the activeHelp statements, or\n    # - file completion will be"
        " performed (so there will be choices after the activeHelp)\n    if ["
        " $hasActiveHelp -eq 1 ]; then\n        if [ ${#completions} -ne 0 ] || ["
        " $((directive & shellCompDirectiveNoFileComp)) -eq 0 ]; then\n           "
        ' __\x01R_debug "Adding activeHelp delimiter"\n            compadd -x "--"\n   '
        "         hasActiveHelp=0\n        fi\n    fi\n\n    if [ $((directive &"
        ' shellCompDirectiveNoSpace)) -ne 0 ]; then\n        __\x01R_debug "Activating'
        ' nospace."\n        noSpace="-S \'\'"\n    fi\n\n    if [ $((directive &'
        " shellCompDirectiveKeepOrder)) -ne 0 ]; then\n        __\x01R_debug"
        ' "Activating keep order."\n        keepOrder="-V"\n    fi\n\n    if ['
        " $((directive & shellCompDirectiveFilterFileExt)) -ne 0 ]; then\n        #"
        " File extension filtering\n        local filteringCmd\n       "
        " filteringCmd='_files'\n        for filter in ${completions[@]}; do\n       "
        "     if [ ${filter[1]} != '*' ]; then\n                # zsh requires a glob"
        ' pattern to do file filtering\n                filter="\\*.$filter"\n         '
        '   fi\n            filteringCmd+=" -g $filter"\n        done\n       '
        ' filteringCmd+=" ${flagPrefix}"\n\n        __\x01R_debug "File filtering'
        ' command: $filteringCmd"\n        _arguments \'*:filename:\'"$filteringCmd"\n '
        "   elif [ $((directive & shellCompDirectiveFilterDirs)) -ne 0 ]; then\n       "
        " # File completion for directories only\n        local subdir\n       "
        ' subdir="${completions[1]}"\n        if [ -n "$subdir" ]; then\n           '
        ' __\x01R_debug "Listing directories in $subdir"\n            pushd "${subdir}"'
        ' >/dev/null 2>&1\n        else\n            __\x01R_debug "Listing directories'
        ' in ."\n        fi\n\n        local result\n        _arguments'
        " '*:dirname:_files -/'\" ${flagPrefix}\"\n        result=$?\n        if [ -n"
        ' "$subdir" ]; then\n            popd >/dev/null 2>&1\n        fi\n       '
        ' return $result\n    else\n        __\x01R_debug "Calling _describe"\n       '
        ' if eval _describe $keepOrder "completions" completions $flagPrefix $noSpace;'
        ' then\n            __\x01R_debug "_describe found some completions"\n\n       '
        "     # Return the success of having called _describe\n            return 0\n  "
        '      else\n            __\x01R_debug "_describe did not find completions."\n '
        '           __\x01R_debug "Checking if we should do file completion."\n        '
        "    if [ $((directive & shellCompDirectiveNoFileComp)) -ne 0 ]; then\n        "
        '        __\x01R_debug "deactivating file completion"\n\n                # We'
        " must return an error code here to let zsh know that there were no\n          "
        "      # completions found by _describe; this is what will trigger other\n     "
        "           # matching algorithms to attempt to find completions.\n            "
        "    # For example zsh can match letters in the middle of words.\n             "
        "   return 1\n            else\n                # Perform file completion\n    "
        '            __\x01R_debug "Activating file completion"\n\n                # We'
        " must return the result of this command, so it must be the\n                #"
        " last command, or else we must store its result to return it.\n               "
        " _arguments '*:filename:_files'\" ${flagPrefix}\"\n            fi\n       "
        " fi\n    fi\n}\n\n# don't run the completion function when being source-ed or"
        ' eval-ed\nif [ "$funcstack[1]" = "_\x01R" ]; then\n    _\x01R\nfi\n'
    )


def fish_template() -> String:
    return (
        "# fish completion for \x01H -*- shell-script -*-\n\nfunction __\x01I_debug\n  "
        '  set -l file "$BASH_COMP_DEBUG_FILE"\n    if test -n "$file"\n        echo'
        ' "$argv" >> $file\n    end\nend\n\nfunction __\x01I_perform_completion\n   '
        ' __\x01I_debug "Starting __\x01I_perform_completion"\n\n    # Extract all args'
        " except the last one\n    set -l args (commandline -opc)\n    # Extract the"
        " last arg and escape it in case it is a space or wildcard\n    set -l lastArg"
        ' (string escape -- (commandline -ct))\n\n    __\x01I_debug "args: $args"\n   '
        ' __\x01I_debug "last arg: $lastArg"\n\n    # Disable ActiveHelp which is not'
        ' supported for fish shell\n    set -l requestComp "\x01U_ACTIVE_HELP=0'
        " $args[1] \x01C $(string join ' ' -- (string escape -- $args[2..-1]))"
        ' $lastArg"\n\n    __\x01I_debug "Calling $requestComp"\n    set -l results'
        " (eval $requestComp 2> /dev/null)\n\n    # Some programs may output extra"
        " empty lines after the directive.\n    # Let's ignore them or else it will"
        " break completion.\n    # Ref: https://github.com/spf13/cobra/issues/1279\n   "
        ' for line in $results[-1..1]\n        if test (string trim -- $line) = ""\n   '
        "         # Found an empty line, remove it\n            set results"
        " $results[1..-2]\n        else\n            # Found non-empty line, we have"
        " our proper output\n            break\n        end\n    end\n\n    set -l"
        " comps $results[1..-2]\n    set -l directiveLine $results[-1]\n\n    # For"
        " Fish, when completing a flag with an = (e.g., <program> -n=<TAB>)\n    #"
        " completions must be prefixed with the flag\n    set -l flagPrefix (string"
        ' match -r -- \'-.*=\' "$lastArg")\n\n    __\x01I_debug "Comps: $comps"\n   '
        ' __\x01I_debug "DirectiveLine: $directiveLine"\n    __\x01I_debug "flagPrefix:'
        ' $flagPrefix"\n\n    for comp in $comps\n        printf "%s%s\\n"'
        ' "$flagPrefix" "$comp"\n    end\n\n    printf "%s\\n"'
        ' "$directiveLine"\nend\n\n# this function limits calls to'
        " __\x01I_perform_completion, by caching the result behind"
        " $__\x01I_perform_completion_once_result\nfunction"
        ' __\x01I_perform_completion_once\n    __\x01I_debug "Starting'
        ' __\x01I_perform_completion_once"\n\n    if test -n'
        ' "$__\x01I_perform_completion_once_result"\n        __\x01I_debug "Seems like'
        ' a valid result already exists, skipping __\x01I_perform_completion"\n       '
        " return 0\n    end\n\n    set --global __\x01I_perform_completion_once_result"
        " (__\x01I_perform_completion)\n    if test -z"
        ' "$__\x01I_perform_completion_once_result"\n        __\x01I_debug "No'
        ' completions, probably due to a failure"\n        return 1\n    end\n\n   '
        ' __\x01I_debug "Performed completions and set'
        ' __\x01I_perform_completion_once_result"\n    return 0\nend\n\n# this function'
        " is used to clear the $__\x01I_perform_completion_once_result variable after"
        " completions are run\nfunction __\x01I_clear_perform_completion_once_result\n "
        '   __\x01I_debug ""\n    __\x01I_debug "========= clearing previously set'
        ' __\x01I_perform_completion_once_result variable =========="\n    set --erase'
        ' __\x01I_perform_completion_once_result\n    __\x01I_debug "Successfully'
        ' erased the variable __\x01I_perform_completion_once_result"\nend\n\nfunction'
        ' __\x01I_requires_order_preservation\n    __\x01I_debug ""\n    __\x01I_debug'
        ' "========= checking if order preservation is required =========="\n\n   '
        " __\x01I_perform_completion_once\n    if test -z"
        ' "$__\x01I_perform_completion_once_result"\n        __\x01I_debug "Error'
        ' determining if order preservation is required"\n        return 1\n    end\n\n'
        "    set -l directive (string sub --start 2"
        ' $__\x01I_perform_completion_once_result[-1])\n    __\x01I_debug "Directive'
        ' is: $directive"\n\n    set -l shellCompDirectiveKeepOrder 32\n    set -l'
        " keeporder (math (math --scale 0 $directive / $shellCompDirectiveKeepOrder) %"
        ' 2)\n    __\x01I_debug "Keeporder is: $keeporder"\n\n    if test $keeporder'
        ' -ne 0\n        __\x01I_debug "This does require order preservation"\n       '
        " return 0\n    end\n\n    __\x01I_debug \"This doesn't require order"
        ' preservation"\n    return 1\nend\n\n\n# This function does two things:\n# -'
        " Obtain the completions and store them in the global __\x01I_comp_results\n# -"
        " Return false if file completion should be performed\nfunction"
        ' __\x01I_prepare_completions\n    __\x01I_debug ""\n    __\x01I_debug'
        ' "========= starting completion logic =========="\n\n    # Start fresh\n   '
        " set --erase __\x01I_comp_results\n\n    __\x01I_perform_completion_once\n   "
        ' __\x01I_debug "Completion results:'
        ' $__\x01I_perform_completion_once_result"\n\n    if test -z'
        ' "$__\x01I_perform_completion_once_result"\n        __\x01I_debug "No'
        ' completion, probably due to a failure"\n        # Might as well do file'
        " completion, in case it helps\n        return 1\n    end\n\n    set -l"
        " directive (string sub --start 2"
        " $__\x01I_perform_completion_once_result[-1])\n    set --global"
        " __\x01I_comp_results $__\x01I_perform_completion_once_result[1..-2]\n\n   "
        ' __\x01I_debug "Completions are: $__\x01I_comp_results"\n    __\x01I_debug'
        ' "Directive is: $directive"\n\n    set -l shellCompDirectiveError 1\n    set'
        " -l shellCompDirectiveNoSpace 2\n    set -l shellCompDirectiveNoFileComp 4\n  "
        "  set -l shellCompDirectiveFilterFileExt 8\n    set -l"
        ' shellCompDirectiveFilterDirs 16\n\n    if test -z "$directive"\n        set'
        " directive 0\n    end\n\n    set -l compErr (math (math --scale 0 $directive /"
        " $shellCompDirectiveError) % 2)\n    if test $compErr -eq 1\n       "
        ' __\x01I_debug "Received error directive: aborting."\n        # Might as well'
        " do file completion, in case it helps\n        return 1\n    end\n\n    set -l"
        " filefilter (math (math --scale 0 $directive /"
        " $shellCompDirectiveFilterFileExt) % 2)\n    set -l dirfilter (math (math"
        " --scale 0 $directive / $shellCompDirectiveFilterDirs) % 2)\n    if test"
        ' $filefilter -eq 1; or test $dirfilter -eq 1\n        __\x01I_debug "File'
        ' extension filtering or directory filtering not supported"\n        # Do full'
        " file completion instead\n        return 1\n    end\n\n    set -l nospace"
        " (math (math --scale 0 $directive / $shellCompDirectiveNoSpace) % 2)\n    set"
        " -l nofiles (math (math --scale 0 $directive / $shellCompDirectiveNoFileComp)"
        ' % 2)\n\n    __\x01I_debug "nospace: $nospace, nofiles: $nofiles"\n\n    # If'
        " we want to prevent a space, or if file completion is NOT disabled,\n    # we"
        " need to count the number of valid completions.\n    # To do so, we will"
        " filter on prefix as the completions we have received\n    # may not already"
        " be filtered so as to allow fish to match on different\n    # criteria than"
        " the prefix.\n    if test $nospace -ne 0; or test $nofiles -eq 0\n        set"
        " -l prefix (commandline -t | string escape --style=regex)\n       "
        ' __\x01I_debug "prefix: $prefix"\n\n        set -l completions (string match'
        ' -r -- "^$prefix.*" $__\x01I_comp_results)\n        set --global'
        ' __\x01I_comp_results $completions\n        __\x01I_debug "Filtered'
        ' completions are: $__\x01I_comp_results"\n\n        # Important not to quote'
        " the variable for count to work\n        set -l numComps (count"
        ' $__\x01I_comp_results)\n        __\x01I_debug "numComps: $numComps"\n\n      '
        "  if test $numComps -eq 1; and test $nospace -ne 0\n            # We must"
        " first split on \\t to get rid of the descriptions to be\n            # able"
        " to check what the actual completion will be.\n            # We don't need"
        " descriptions anyway since there is only a single\n            # real"
        " completion which the shell will expand immediately.\n            set -l split"
        " (string split --max 1 \\t $__\x01I_comp_results[1])\n\n            # Fish"
        " won't add a space if the completion ends with any\n            # of the"
        " following characters: @=/:.,\n            set -l lastChar (string sub -s -1"
        ' -- $split)\n            if not string match -r -q "[@=/:.,]" -- "$lastChar"\n'
        '                # In other cases, to support the "nospace" directive we trick'
        " the shell\n                # by outputting an extra, longer completion.\n    "
        '            __\x01I_debug "Adding second completion to perform nospace'
        ' directive"\n                set --global __\x01I_comp_results $split[1]'
        ' $split[1].\n                __\x01I_debug "Completions are now:'
        ' $__\x01I_comp_results"\n            end\n        end\n\n        if test'
        " $numComps -eq 0; and test $nofiles -eq 0\n            # To be consistent with"
        " bash and zsh, we only trigger file\n            # completion when there are"
        ' no other completions\n            __\x01I_debug "Requesting file'
        ' completion"\n            return 1\n        end\n    end\n\n    return'
        " 0\nend\n\n# Since Fish completions are only loaded once the user triggers"
        " them, we trigger them ourselves\n# so we can properly delete any completions"
        " provided by another script.\n# Only do this if the program can be found, or"
        " else fish may print some errors; besides,\n# the existing completions will"
        ' only be loaded if the program can be found.\nif type -q "\x01R"\n    # The'
        " space after the program name is essential to trigger completion for the"
        " program\n    # and not completion of the program name itself.\n    # Also, we"
        " use '> /dev/null 2>&1' since '&>' is not supported in older versions of"
        ' fish.\n    complete --do-complete "\x01R " > /dev/null 2>&1\nend\n\n# Remove'
        " any pre-existing completions for the program since we will be handling all of"
        " them.\ncomplete -c \x01R -e\n\n# this will get called after the two calls"
        " below and clear the $__\x01I_perform_completion_once_result global\ncomplete"
        " -c \x01R -n '__\x01I_clear_perform_completion_once_result'\n# The call to"
        " __\x01I_prepare_completions will setup __\x01I_comp_results\n# which provides"
        " the program's completion choices.\n# If this doesn't require order"
        " preservation, we don't use the -k flag\ncomplete -c \x01R -n 'not"
        " __\x01I_requires_order_preservation && __\x01I_prepare_completions' -f -a"
        " '$__\x01I_comp_results'\n# otherwise we use the -k flag\ncomplete -k -c"
        " \x01R -n '__\x01I_requires_order_preservation &&"
        " __\x01I_prepare_completions' -f -a '$__\x01I_comp_results'\n"
    )


def powershell_template() -> String:
    return (
        "# powershell completion for \x01H -*- shell-script -*-\n\nfunction"
        ' __\x01R_debug {\n    if ($env:BASH_COMP_DEBUG_FILE) {\n        "$args" |'
        ' Out-File -Append -FilePath "$env:BASH_COMP_DEBUG_FILE"\n    }\n}\n\nfilter'
        " __\x01R_escapeStringWithSpecialChars {\n    $_ -replace"
        " '\\s|#|@|\\$|;|,|''|\\{|\\}|\\(|\\)|\"|`|\\||<|>|&','`$&'\n}\n\n[scriptblock]${__\x01ICompleterBlock}"
        " = {\n    param(\n            $WordToComplete,\n            $CommandAst,\n    "
        "        $CursorPosition\n        )\n\n    # Get the current command line and"
        " convert into a string\n    $Command = $CommandAst.CommandElements\n   "
        ' $Command = "$Command"\n\n    __\x01R_debug ""\n    __\x01R_debug "========='
        ' starting completion logic =========="\n    __\x01R_debug "WordToComplete:'
        ' $WordToComplete Command: $Command CursorPosition: $CursorPosition"\n\n    #'
        " The user could have moved the cursor backwards on the command-line.\n    # We"
        " need to trigger completion from the $CursorPosition location, so we need\n   "
        " # to truncate the command-line ($Command) up to the $CursorPosition"
        " location.\n    # Make sure the $Command is longer then the $CursorPosition"
        " before we truncate.\n    # This happens because the $Command does not include"
        " the last space.\n    if ($Command.Length -gt $CursorPosition) {\n       "
        " $Command=$Command.Substring(0,$CursorPosition)\n    }\n    __\x01R_debug"
        ' "Truncated command: $Command"\n\n    $ShellCompDirectiveError=1\n   '
        " $ShellCompDirectiveNoSpace=2\n    $ShellCompDirectiveNoFileComp=4\n   "
        " $ShellCompDirectiveFilterFileExt=8\n    $ShellCompDirectiveFilterDirs=16\n   "
        " $ShellCompDirectiveKeepOrder=32\n\n    # Prepare the command to request"
        " completions for the program.\n    # Split the command at the first space to"
        " separate the program and arguments.\n    $Program,$Arguments ="
        ' $Command.Split(" ",2)\n\n    $RequestComp="$Program \x01C $Arguments"\n   '
        ' __\x01R_debug "RequestComp: $RequestComp"\n\n    # we cannot use'
        " $WordToComplete because it\n    # has the wrong values if the cursor was"
        ' moved\n    # so use the last argument\n    if ($WordToComplete -ne "" ) {\n  '
        '      $WordToComplete = $Arguments.Split(" ")[-1]\n    }\n    __\x01R_debug'
        ' "New WordToComplete: $WordToComplete"\n\n\n    # Check for flag with equal'
        ' sign\n    $IsEqualFlag = ($WordToComplete -Like "--*=*" )\n    if ('
        ' $IsEqualFlag ) {\n        __\x01R_debug "Completing equal sign flag"\n       '
        " # Remove the flag part\n        $Flag,$WordToComplete ="
        ' $WordToComplete.Split("=",2)\n    }\n\n    if ( $WordToComplete -eq "" -And ('
        " -Not $IsEqualFlag )) {\n        # If the last parameter is complete (there is"
        " a space following it)\n        # We add an extra empty parameter so we can"
        ' indicate this to the go method.\n        __\x01R_debug "Adding extra empty'
        ' parameter"\n        # PowerShell 7.2+ changed the way how the arguments are'
        " passed to executables,\n        # so for pre-7.2 or when Legacy argument"
        ' passing is enabled we need to use\n        # `"`" to pass an empty argument,'
        " a \"\" or '' does not work!!!\n        if ($PSVersionTable.PsVersion -lt"
        " [version]'7.2.0' -or\n            ($PSVersionTable.PsVersion -lt"
        " [version]'7.3.0' -and -not"
        ' [ExperimentalFeature]::IsEnabled("PSNativeCommandArgumentPassing")) -or\n    '
        "        (($PSVersionTable.PsVersion -ge [version]'7.3.0' -or"
        ' [ExperimentalFeature]::IsEnabled("PSNativeCommandArgumentPassing")) -and\n   '
        "           $PSNativeCommandArgumentPassing -eq 'Legacy')) {\n            "
        ' $RequestComp="$RequestComp" + \' `"`"\'\n        } else {\n            '
        ' $RequestComp="$RequestComp" + \' ""\'\n        }\n    }\n\n    __\x01R_debug'
        ' "Calling $RequestComp"\n    # First disable ActiveHelp which is not supported'
        " for Powershell\n    ${env:\x01U_ACTIVE_HELP}=0\n\n    #call the command store"
        " the output in $out and redirect stderr and stdout to null\n    # $Out is an"
        " array contains each line per element\n    Invoke-Expression -OutVariable out"
        ' "$RequestComp" 2>&1 | Out-Null\n\n    # get directive from last line\n   '
        " [int]$Directive = $Out[-1].TrimStart(':')\n    if ($Directive -eq \"\") {\n  "
        "      # There is no directive specified\n        $Directive = 0\n    }\n   "
        ' __\x01R_debug "The completion directive is: $Directive"\n\n    # remove'
        " directive (last element) from out\n    $Out = $Out | Where-Object { $_ -ne"
        ' $Out[-1] }\n    __\x01R_debug "The completions are: $Out"\n\n    if'
        " (($Directive -band $ShellCompDirectiveError) -ne 0 ) {\n        # Error code."
        '  No completion.\n        __\x01R_debug "Received error from custom completion'
        ' go code"\n        return\n    }\n\n    $Longest = 0\n    [Array]$Values ='
        " $Out | ForEach-Object {\n        #Split the output in name and description\n "
        '       $Name, $Description = $_.Split("`t",2)\n        __\x01R_debug "Name:'
        ' $Name Description: $Description"\n\n        # Look for the longest completion'
        " so that we can format things nicely\n        if ($Longest -lt $Name.Length)"
        " {\n            $Longest = $Name.Length\n        }\n\n        # Set the"
        " description to a one space string if there is none set.\n        # This is"
        " needed because the CompletionResult does not accept an empty string as"
        ' argument\n        if (-Not $Description) {\n            $Description = " "\n '
        "       }\n        New-Object -TypeName PSCustomObject -Property @{\n          "
        '  Name = "$Name"\n            Description = "$Description"\n        }\n   '
        ' }\n\n\n    $Space = " "\n    if (($Directive -band'
        " $ShellCompDirectiveNoSpace) -ne 0 ) {\n        # remove the space here\n     "
        '   __\x01R_debug "ShellCompDirectiveNoSpace is called"\n        $Space = ""\n '
        "   }\n\n    if ((($Directive -band $ShellCompDirectiveFilterFileExt) -ne 0 )"
        " -or\n       (($Directive -band $ShellCompDirectiveFilterDirs) -ne 0 ))  {\n  "
        '      __\x01R_debug "ShellCompDirectiveFilterFileExt'
        ' ShellCompDirectiveFilterDirs are not supported"\n\n        # return here to'
        " prevent the completion of the extensions\n        return\n    }\n\n   "
        " $Values = $Values | Where-Object {\n        # filter the result\n       "
        ' $_.Name -like "$WordToComplete*"\n\n        # Join the flag back if we have'
        " an equal sign flag\n        if ( $IsEqualFlag ) {\n            __\x01R_debug"
        ' "Join the equal sign flag back to the completion value"\n            $_.Name'
        ' = $Flag + "=" + $_.Name\n        }\n    }\n\n    # we sort the values in'
        " ascending order by name if keep order isn't passed\n    if (($Directive"
        " -band $ShellCompDirectiveKeepOrder) -eq 0 ) {\n        $Values = $Values |"
        " Sort-Object -Property Name\n    }\n\n    if (($Directive -band"
        " $ShellCompDirectiveNoFileComp) -ne 0 ) {\n        __\x01R_debug"
        ' "ShellCompDirectiveNoFileComp is called"\n\n        if ($Values.Length -eq 0)'
        " {\n            # Just print an empty string here so the\n            # shell"
        " does not start to complete paths.\n            # We cannot use"
        " CompletionResult here because\n            # it does not accept an empty"
        ' string as argument.\n            ""\n            return\n        }\n    }\n\n'
        "    # Get the current mode\n    $Mode = (Get-PSReadLineKeyHandler |"
        ' Where-Object {$_.Key -eq "Tab" }).Function\n    __\x01R_debug "Mode:'
        ' $Mode"\n\n    $Values | ForEach-Object {\n\n        # store temporary because'
        " switch will overwrite $_\n        $comp = $_\n\n        # PowerShell supports"
        " three different completion modes\n        # - TabCompleteNext (default"
        " windows style - on each key press the next option is displayed)\n        # -"
        " Complete (works like bash)\n        # - MenuComplete (works like zsh)\n      "
        "  # You set the mode with Set-PSReadLineKeyHandler -Key Tab -Function"
        " <mode>\n\n        # CompletionResult Arguments:\n        # 1) CompletionText"
        " text to be used as the auto completion result\n        # 2) ListItemText  "
        " text to be displayed in the suggestion list\n        # 3) ResultType     type"
        " of completion result\n        # 4) ToolTip        text for the tooltip with"
        " details about the object\n\n        switch ($Mode) {\n\n            # bash"
        ' like\n            "Complete" {\n\n                if ($Values.Length -eq 1)'
        ' {\n                    __\x01R_debug "Only one completion left"\n\n          '
        "          # insert space after value\n                    $CompletionText ="
        " $($comp.Name | __\x01R_escapeStringWithSpecialChars) + $Space\n              "
        '      if ($ExecutionContext.SessionState.LanguageMode -eq "FullLanguage"){\n  '
        "                     "
        " [System.Management.Automation.CompletionResult]::new($CompletionText,"
        ' "$($comp.Name)", \'ParameterValue\', "$($comp.Description)")\n               '
        "     } else {\n                        $CompletionText\n                   "
        " }\n\n                } else {\n                    # Add the proper number of"
        " spaces to align the descriptions\n                    while($comp.Name.Length"
        ' -lt $Longest) {\n                        $comp.Name = $comp.Name + " "\n     '
        "               }\n\n                    # Check for empty description and only"
        ' add parentheses if needed\n                    if ($($comp.Description) -eq "'
        ' " ) {\n                        $Description = ""\n                    } else'
        ' {\n                        $Description = "  ($($comp.Description))"\n       '
        "             }\n\n                    $CompletionText ="
        ' "$($comp.Name)$Description"\n                    if'
        ' ($ExecutionContext.SessionState.LanguageMode -eq "FullLanguage"){\n          '
        "             "
        " [System.Management.Automation.CompletionResult]::new($CompletionText,"
        ' "$($comp.Name)$Description", \'ParameterValue\', "$($comp.Description)")\n   '
        "                 } else {\n                        $CompletionText\n          "
        "          }\n                }\n             }\n\n            # zsh like\n    "
        '        "MenuComplete" {\n                # insert space after value\n        '
        "        # MenuComplete will automatically show the ToolTip of\n               "
        " # the highlighted value at the bottom of the suggestions.\n\n               "
        " $CompletionText = $($comp.Name | __\x01R_escapeStringWithSpecialChars) +"
        " $Space\n                if ($ExecutionContext.SessionState.LanguageMode -eq"
        ' "FullLanguage"){\n                   '
        " [System.Management.Automation.CompletionResult]::new($CompletionText,"
        ' "$($comp.Name)", \'ParameterValue\', "$($comp.Description)")\n               '
        " } else {\n                    $CompletionText\n                }\n           "
        " }\n\n            # TabCompleteNext and in case we get something unknown\n    "
        "        Default {\n                # Like MenuComplete but we don't want to"
        " add a space here because\n                # the user need to press space"
        " anyway to get the completion.\n                # Description will not be"
        " shown because that's not possible with TabCompleteNext\n\n               "
        " $CompletionText = $($comp.Name | __\x01R_escapeStringWithSpecialChars)\n     "
        "           if ($ExecutionContext.SessionState.LanguageMode -eq"
        ' "FullLanguage"){\n                   '
        " [System.Management.Automation.CompletionResult]::new($CompletionText,"
        ' "$($comp.Name)", \'ParameterValue\', "$($comp.Description)")\n               '
        " } else {\n                    $CompletionText\n                }\n           "
        " }\n        }\n\n    }\n}\n\nRegister-ArgumentCompleter -CommandName '\x01R'"
        " -ScriptBlock ${__\x01ICompleterBlock}\n"
    )


def bash_v1_template() -> String:
    return (
        "# bash completion for \x01H -*- shell-script -*-\n\n__\x01R_debug()\n{\n    if"
        ' [[ -n ${BASH_COMP_DEBUG_FILE:-} ]]; then\n        echo "$*" >>'
        ' "${BASH_COMP_DEBUG_FILE}"\n    fi\n}\n\n# Homebrew on Macs have version 1.3'
        " of bash-completion which doesn't include\n# _init_completion. This is a very"
        " minimal version of that function.\n__\x01R_init_completion()\n{\n   "
        ' COMPREPLY=()\n    _get_comp_words_by_ref "$@" cur prev words'
        " cword\n}\n\n__\x01R_index_of_word()\n{\n    local w word=$1\n    shift\n   "
        ' index=0\n    for w in "$@"; do\n        [[ $w = "$word" ]] && return\n       '
        " index=$((index+1))\n    done\n    index=-1\n}\n\n__\x01R_contains_word()\n{\n"
        '    local w word=$1; shift\n    for w in "$@"; do\n        [[ $w = "$word" ]]'
        " && return\n    done\n    return"
        " 1\n}\n\n__\x01R_handle_go_custom_completion()\n{\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: cur is ${cur}, words[*] is ${words[*]}, #words[@] is'
        ' ${#words[@]}"\n\n    local shellCompDirectiveError=1\n    local'
        " shellCompDirectiveNoSpace=2\n    local shellCompDirectiveNoFileComp=4\n   "
        " local shellCompDirectiveFilterFileExt=8\n    local"
        " shellCompDirectiveFilterDirs=16\n\n    local out requestComp lastParam"
        " lastChar comp directive args\n\n    # Prepare the command to request"
        " completions for the program.\n    # Calling ${words[0]} instead of directly"
        ' \x01R allows handling aliases\n    args=("${words[@]:1}")\n    # Disable'
        " ActiveHelp which is not supported for bash completion v1\n   "
        ' requestComp="\x01U_ACTIVE_HELP=0 ${words[0]} __completeNoDesc ${args[*]}"\n\n'
        "    lastParam=${words[$((${#words[@]}-1))]}\n   "
        " lastChar=${lastParam:$((${#lastParam}-1)):1}\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: lastParam ${lastParam}, lastChar ${lastChar}"\n\n    if [ -z'
        ' "${cur}" ] && [ "${lastChar}" != "=" ]; then\n        # If the last parameter'
        " is complete (there is a space following it)\n        # We add an extra empty"
        " parameter so we can indicate this to the go method.\n        __\x01R_debug"
        ' "${FUNCNAME[0]}: Adding extra empty parameter"\n       '
        ' requestComp="${requestComp} \\"\\""\n    fi\n\n    __\x01R_debug'
        ' "${FUNCNAME[0]}: calling ${requestComp}"\n    # Use eval to handle any'
        ' environment variables and such\n    out=$(eval "${requestComp}"'
        " 2>/dev/null)\n\n    # Extract the directive integer at the very end of the"
        " output following a colon (:)\n    directive=${out##*:}\n    # Remove the"
        ' directive\n    out=${out%:*}\n    if [ "${directive}" = "${out}" ]; then\n   '
        "     # There is not directive specified\n        directive=0\n    fi\n   "
        ' __\x01R_debug "${FUNCNAME[0]}: the completion directive is: ${directive}"\n  '
        '  __\x01R_debug "${FUNCNAME[0]}: the completions are: ${out}"\n\n    if ['
        " $((directive & shellCompDirectiveError)) -ne 0 ]; then\n        # Error code."
        '  No completion.\n        __\x01R_debug "${FUNCNAME[0]}: received error from'
        ' custom completion go code"\n        return\n    else\n        if ['
        " $((directive & shellCompDirectiveNoSpace)) -ne 0 ]; then\n            if [["
        ' $(type -t compopt) = "builtin" ]]; then\n                __\x01R_debug'
        ' "${FUNCNAME[0]}: activating no space"\n                compopt -o nospace\n  '
        "          fi\n        fi\n        if [ $((directive &"
        " shellCompDirectiveNoFileComp)) -ne 0 ]; then\n            if [[ $(type -t"
        ' compopt) = "builtin" ]]; then\n                __\x01R_debug "${FUNCNAME[0]}:'
        ' activating no file completion"\n                compopt +o default\n         '
        "   fi\n        fi\n    fi\n\n    if [ $((directive &"
        " shellCompDirectiveFilterFileExt)) -ne 0 ]; then\n        # File extension"
        " filtering\n        local fullFilter filter filteringCmd\n        # Do not use"
        " quotes around the $out variable or else newline\n        # characters will be"
        ' kept.\n        for filter in ${out}; do\n            fullFilter+="$filter|"\n'
        '        done\n\n        filteringCmd="_filedir $fullFilter"\n       '
        ' __\x01R_debug "File filtering command: $filteringCmd"\n       '
        " $filteringCmd\n    elif [ $((directive & shellCompDirectiveFilterDirs)) -ne 0"
        " ]; then\n        # File completion for directories only\n        local"
        " subdir\n        # Use printf to strip any trailing newline\n       "
        ' subdir=$(printf "%s" "${out}")\n        if [ -n "$subdir" ]; then\n          '
        '  __\x01R_debug "Listing directories in $subdir"\n           '
        ' __\x01R_handle_subdirs_in_dir_flag "$subdir"\n        else\n           '
        ' __\x01R_debug "Listing directories in ."\n            _filedir -d\n       '
        " fi\n    else\n        while IFS='' read -r comp; do\n           "
        ' COMPREPLY+=("$comp")\n        done < <(compgen -W "${out}" -- "$cur")\n   '
        ' fi\n}\n\n__\x01R_handle_reply()\n{\n    __\x01R_debug "${FUNCNAME[0]}"\n   '
        " local comp\n    case $cur in\n        -*)\n            if [[ $(type -t"
        ' compopt) = "builtin" ]]; then\n                compopt -o nospace\n          '
        "  fi\n            local allflags\n            if [ ${#must_have_one_flag[@]}"
        ' -ne 0 ]; then\n                allflags=("${must_have_one_flag[@]}")\n       '
        '     else\n                allflags=("${flags[*]} ${two_word_flags[*]}")\n    '
        "        fi\n            while IFS='' read -r comp; do\n               "
        ' COMPREPLY+=("$comp")\n            done < <(compgen -W "${allflags[*]}" --'
        ' "$cur")\n            if [[ $(type -t compopt) = "builtin" ]]; then\n         '
        '       [[ "${COMPREPLY[0]}" == *= ]] || compopt +o nospace\n            fi\n\n'
        "            # complete after --flag=abc\n            if [[ $cur == *=* ]];"
        ' then\n                if [[ $(type -t compopt) = "builtin" ]]; then\n        '
        "            compopt +o nospace\n                fi\n\n                local"
        ' index flag\n                flag="${cur%=*}"\n               '
        ' __\x01R_index_of_word "${flag}" "${flags_with_completion[@]}"\n              '
        "  COMPREPLY=()\n                if [[ ${index} -ge 0 ]]; then\n               "
        '     PREFIX=""\n                    cur="${cur#*=}"\n                   '
        ' ${flags_completion[${index}]}\n                    if [ -n "${ZSH_VERSION:-}"'
        " ]; then\n                        # zsh completion needs --flag= prefix\n     "
        '                   eval "COMPREPLY=( \\"\\${COMPREPLY[@]/#/${flag}=}\\" )"\n  '
        "                  fi\n                fi\n            fi\n\n            if [["
        ' -z "${flag_parsing_disabled}" ]]; then\n                # If flag parsing is'
        " enabled, we have completed the flags and can return.\n                # If"
        " flag parsing is disabled, we may not know all (or any) of the flags, so we"
        " fallthrough\n                # to possibly call"
        " handle_go_custom_completion.\n                return 0;\n            fi\n    "
        "        ;;\n    esac\n\n    # check if we are handling a flag with special"
        ' work handling\n    local index\n    __\x01R_index_of_word "${prev}"'
        ' "${flags_with_completion[@]}"\n    if [[ ${index} -ge 0 ]]; then\n       '
        " ${flags_completion[${index}]}\n        return\n    fi\n\n    # we are parsing"
        " a flag and don't have a special handler, no completion\n    if [[ ${cur} !="
        ' "${words[cword]}" ]]; then\n        return\n    fi\n\n    local completions\n'
        '    completions=("${commands[@]}")\n    if [[ ${#must_have_one_noun[@]} -ne 0'
        ' ]]; then\n        completions+=("${must_have_one_noun[@]}")\n    elif [[ -n'
        ' "${has_completion_function}" ]]; then\n        # if a go completion function'
        " is provided, defer to that function\n       "
        " __\x01R_handle_go_custom_completion\n    fi\n    if [["
        " ${#must_have_one_flag[@]} -ne 0 ]]; then\n       "
        " completions+=(\"${must_have_one_flag[@]}\")\n    fi\n    while IFS='' read -r"
        ' comp; do\n        COMPREPLY+=("$comp")\n    done < <(compgen -W'
        ' "${completions[*]}" -- "$cur")\n\n    if [[ ${#COMPREPLY[@]} -eq 0 &&'
        " ${#noun_aliases[@]} -gt 0 && ${#must_have_one_noun[@]} -ne 0 ]]; then\n      "
        "  while IFS='' read -r comp; do\n            COMPREPLY+=(\"$comp\")\n       "
        ' done < <(compgen -W "${noun_aliases[*]}" -- "$cur")\n    fi\n\n    if [['
        " ${#COMPREPLY[@]} -eq 0 ]]; then\n        if declare -F __\x01R_custom_func"
        " >/dev/null; then\n            # try command name qualified custom func\n     "
        "       __\x01R_custom_func\n        else\n            # otherwise fall back to"
        " unqualified for compatibility\n            declare -F __custom_func"
        " >/dev/null && __custom_func\n        fi\n    fi\n\n    # available in"
        " bash-completion >= 2, not always present on macOS\n    if declare -F"
        " __ltrim_colon_completions >/dev/null; then\n        __ltrim_colon_completions"
        ' "$cur"\n    fi\n\n    # If there is only 1 completion and it is a flag with'
        " an = it will be completed\n    # but we don't want a space after the =\n   "
        ' if [[ "${#COMPREPLY[@]}" -eq "1" ]] && [[ $(type -t compopt) = "builtin" ]]'
        ' && [[ "${COMPREPLY[0]}" == --*= ]]; then\n       compopt -o nospace\n   '
        " fi\n}\n\n# The arguments should be in the form"
        ' "ext1|ext2|extn"\n__\x01R_handle_filename_extension_flag()\n{\n    local'
        ' ext="$1"\n    _filedir'
        ' "@(${ext})"\n}\n\n__\x01R_handle_subdirs_in_dir_flag()\n{\n    local'
        ' dir="$1"\n    pushd "${dir}" >/dev/null 2>&1 && _filedir -d && popd'
        " >/dev/null 2>&1 || return\n}\n\n__\x01R_handle_flag()\n{\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n\n    # if a command'
        " required a flag, and we found it, unset must_have_one_flag()\n    local"
        ' flagname=${words[c]}\n    local flagvalue=""\n    # if the word contained an'
        ' =\n    if [[ ${words[c]} == *"="* ]]; then\n        flagvalue=${flagname#*=}'
        " # take in as flagvalue after the =\n        flagname=${flagname%=*} # strip"
        ' everything after the =\n        flagname="${flagname}=" # but put the ='
        ' back\n    fi\n    __\x01R_debug "${FUNCNAME[0]}: looking for ${flagname}"\n  '
        '  if __\x01R_contains_word "${flagname}" "${must_have_one_flag[@]}"; then\n   '
        "     must_have_one_flag=()\n    fi\n\n    # if you set a flag which only"
        " applies to this command, don't show subcommands\n    if"
        ' __\x01R_contains_word "${flagname}" "${local_nonpersistent_flags[@]}"; then\n'
        "      commands=()\n    fi\n\n    # keep flag value with flagname as flaghash\n"
        "    # flaghash variable is an associative array which is only supported in"
        ' bash > 3.\n    if [[ -z "${BASH_VERSION:-}" || "${BASH_VERSINFO[0]:-}" -gt 3'
        ' ]]; then\n        if [ -n "${flagvalue}" ] ; then\n           '
        ' flaghash[${flagname}]=${flagvalue}\n        elif [ -n "${words[ $((c+1)) ]}"'
        " ] ; then\n            flaghash[${flagname}]=${words[ $((c+1)) ]}\n       "
        ' else\n            flaghash[${flagname}]="true" # pad "true" for bool flag\n  '
        "      fi\n    fi\n\n    # skip the argument to a two word flag\n    if [["
        ' ${words[c]} != *"="* ]] && __\x01R_contains_word "${words[c]}"'
        ' "${two_word_flags[@]}"; then\n        __\x01R_debug "${FUNCNAME[0]}: found a'
        ' flag ${words[c]}, skip the next argument"\n        c=$((c+1))\n        # if'
        " we are looking for a flags value, don't show commands\n        if [[ $c -eq"
        " $cword ]]; then\n            commands=()\n        fi\n    fi\n\n   "
        " c=$((c+1))\n\n}\n\n__\x01R_handle_noun()\n{\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n\n    if'
        ' __\x01R_contains_word "${words[c]}" "${must_have_one_noun[@]}"; then\n       '
        ' must_have_one_noun=()\n    elif __\x01R_contains_word "${words[c]}"'
        ' "${noun_aliases[@]}"; then\n        must_have_one_noun=()\n    fi\n\n   '
        ' nouns+=("${words[c]}")\n    c=$((c+1))\n}\n\n__\x01R_handle_command()\n{\n   '
        ' __\x01R_debug "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n\n    local'
        " next_command\n    if [[ -n ${last_command} ]]; then\n       "
        ' next_command="_${last_command}_${words[c]//:/__}"\n    else\n        if [[ $c'
        ' -eq 0 ]]; then\n            next_command="_\x01R_root_command"\n       '
        ' else\n            next_command="_${words[c]//:/__}"\n        fi\n    fi\n   '
        ' c=$((c+1))\n    __\x01R_debug "${FUNCNAME[0]}: looking for ${next_command}"\n'
        '    declare -F "$next_command" >/dev/null &&'
        " $next_command\n}\n\n__\x01R_handle_word()\n{\n    if [[ $c -ge $cword ]];"
        " then\n        __\x01R_handle_reply\n        return\n    fi\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n    if [[ "${words[c]}" =='
        " -* ]]; then\n        __\x01R_handle_flag\n    elif __\x01R_contains_word"
        ' "${words[c]}" "${commands[@]}"; then\n        __\x01R_handle_command\n   '
        " elif [[ $c -eq 0 ]]; then\n        __\x01R_handle_command\n    elif"
        ' __\x01R_contains_word "${words[c]}" "${command_aliases[@]}"; then\n        #'
        " aliashash variable is an associative array which is only supported in bash >"
        ' 3.\n        if [[ -z "${BASH_VERSION:-}" || "${BASH_VERSINFO[0]:-}" -gt 3 ]];'
        " then\n            words[c]=${aliashash[${words[c]}]}\n           "
        " __\x01R_handle_command\n        else\n            __\x01R_handle_noun\n      "
        "  fi\n    else\n        __\x01R_handle_noun\n    fi\n   "
        ' __\x01R_handle_word\n}\n\n_\x01F_sub()\n{\n    last_command="\x01F_sub"\n\n  '
        "  command_aliases=()\n\n    commands=()\n\n    flags=()\n   "
        " two_word_flags=()\n    local_nonpersistent_flags=()\n   "
        " flags_with_completion=()\n    flags_completion=()\n\n\n   "
        " must_have_one_flag=()\n    must_have_one_noun=()\n   "
        ' noun_aliases=()\n}\n\n_\x01F_root_command()\n{\n    last_command="\x01F"\n\n '
        '   command_aliases=()\n\n    commands=()\n    commands+=("sub")\n\n   '
        " flags=()\n    two_word_flags=()\n    local_nonpersistent_flags=()\n   "
        " flags_with_completion=()\n    flags_completion=()\n\n\n   "
        " must_have_one_flag=()\n    must_have_one_noun=()\n   "
        " noun_aliases=()\n}\n\n__start_\x01F()\n{\n    local cur prev words cword"
        " split\n    declare -A flaghash 2>/dev/null || :\n    declare -A aliashash"
        " 2>/dev/null || :\n    if declare -F _init_completion >/dev/null 2>&1; then\n "
        "       _init_completion -s || return\n    else\n       "
        ' __\x01F_init_completion -n "=" || return\n    fi\n\n    local c=0\n    local'
        " flag_parsing_disabled=\n    local flags=()\n    local two_word_flags=()\n   "
        " local local_nonpersistent_flags=()\n    local flags_with_completion=()\n   "
        ' local flags_completion=()\n    local commands=("\x01F")\n    local'
        " command_aliases=()\n    local must_have_one_flag=()\n    local"
        ' must_have_one_noun=()\n    local has_completion_function=""\n    local'
        ' last_command=""\n    local nouns=()\n    local noun_aliases=()\n\n   '
        ' __\x01F_handle_word\n}\n\nif [[ $(type -t compopt) = "builtin" ]]; then\n   '
        " complete -o default -F __start_\x01F \x01F\nelse\n    complete -o default -o"
        " nospace -F __start_\x01F \x01F\nfi\n\n# ex: ts=4 sw=4 et filetype=sh\n"
    )


def bash_v1_pre() -> String:
    return (
        "# bash completion for \x01H -*- shell-script -*-\n\n__\x01R_debug()\n{\n    if"
        ' [[ -n ${BASH_COMP_DEBUG_FILE:-} ]]; then\n        echo "$*" >>'
        ' "${BASH_COMP_DEBUG_FILE}"\n    fi\n}\n\n# Homebrew on Macs have version 1.3'
        " of bash-completion which doesn't include\n# _init_completion. This is a very"
        " minimal version of that function.\n__\x01R_init_completion()\n{\n   "
        ' COMPREPLY=()\n    _get_comp_words_by_ref "$@" cur prev words'
        " cword\n}\n\n__\x01R_index_of_word()\n{\n    local w word=$1\n    shift\n   "
        ' index=0\n    for w in "$@"; do\n        [[ $w = "$word" ]] && return\n       '
        " index=$((index+1))\n    done\n    index=-1\n}\n\n__\x01R_contains_word()\n{\n"
        '    local w word=$1; shift\n    for w in "$@"; do\n        [[ $w = "$word" ]]'
        " && return\n    done\n    return"
        " 1\n}\n\n__\x01R_handle_go_custom_completion()\n{\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: cur is ${cur}, words[*] is ${words[*]}, #words[@] is'
        ' ${#words[@]}"\n\n    local shellCompDirectiveError=1\n    local'
        " shellCompDirectiveNoSpace=2\n    local shellCompDirectiveNoFileComp=4\n   "
        " local shellCompDirectiveFilterFileExt=8\n    local"
        " shellCompDirectiveFilterDirs=16\n\n    local out requestComp lastParam"
        " lastChar comp directive args\n\n    # Prepare the command to request"
        " completions for the program.\n    # Calling ${words[0]} instead of directly"
        ' \x01R allows handling aliases\n    args=("${words[@]:1}")\n    # Disable'
        " ActiveHelp which is not supported for bash completion v1\n   "
        ' requestComp="\x01U_ACTIVE_HELP=0 ${words[0]} __completeNoDesc ${args[*]}"\n\n'
        "    lastParam=${words[$((${#words[@]}-1))]}\n   "
        " lastChar=${lastParam:$((${#lastParam}-1)):1}\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: lastParam ${lastParam}, lastChar ${lastChar}"\n\n    if [ -z'
        ' "${cur}" ] && [ "${lastChar}" != "=" ]; then\n        # If the last parameter'
        " is complete (there is a space following it)\n        # We add an extra empty"
        " parameter so we can indicate this to the go method.\n        __\x01R_debug"
        ' "${FUNCNAME[0]}: Adding extra empty parameter"\n       '
        ' requestComp="${requestComp} \\"\\""\n    fi\n\n    __\x01R_debug'
        ' "${FUNCNAME[0]}: calling ${requestComp}"\n    # Use eval to handle any'
        ' environment variables and such\n    out=$(eval "${requestComp}"'
        " 2>/dev/null)\n\n    # Extract the directive integer at the very end of the"
        " output following a colon (:)\n    directive=${out##*:}\n    # Remove the"
        ' directive\n    out=${out%:*}\n    if [ "${directive}" = "${out}" ]; then\n   '
        "     # There is not directive specified\n        directive=0\n    fi\n   "
        ' __\x01R_debug "${FUNCNAME[0]}: the completion directive is: ${directive}"\n  '
        '  __\x01R_debug "${FUNCNAME[0]}: the completions are: ${out}"\n\n    if ['
        " $((directive & shellCompDirectiveError)) -ne 0 ]; then\n        # Error code."
        '  No completion.\n        __\x01R_debug "${FUNCNAME[0]}: received error from'
        ' custom completion go code"\n        return\n    else\n        if ['
        " $((directive & shellCompDirectiveNoSpace)) -ne 0 ]; then\n            if [["
        ' $(type -t compopt) = "builtin" ]]; then\n                __\x01R_debug'
        ' "${FUNCNAME[0]}: activating no space"\n                compopt -o nospace\n  '
        "          fi\n        fi\n        if [ $((directive &"
        " shellCompDirectiveNoFileComp)) -ne 0 ]; then\n            if [[ $(type -t"
        ' compopt) = "builtin" ]]; then\n                __\x01R_debug "${FUNCNAME[0]}:'
        ' activating no file completion"\n                compopt +o default\n         '
        "   fi\n        fi\n    fi\n\n    if [ $((directive &"
        " shellCompDirectiveFilterFileExt)) -ne 0 ]; then\n        # File extension"
        " filtering\n        local fullFilter filter filteringCmd\n        # Do not use"
        " quotes around the $out variable or else newline\n        # characters will be"
        ' kept.\n        for filter in ${out}; do\n            fullFilter+="$filter|"\n'
        '        done\n\n        filteringCmd="_filedir $fullFilter"\n       '
        ' __\x01R_debug "File filtering command: $filteringCmd"\n       '
        " $filteringCmd\n    elif [ $((directive & shellCompDirectiveFilterDirs)) -ne 0"
        " ]; then\n        # File completion for directories only\n        local"
        " subdir\n        # Use printf to strip any trailing newline\n       "
        ' subdir=$(printf "%s" "${out}")\n        if [ -n "$subdir" ]; then\n          '
        '  __\x01R_debug "Listing directories in $subdir"\n           '
        ' __\x01R_handle_subdirs_in_dir_flag "$subdir"\n        else\n           '
        ' __\x01R_debug "Listing directories in ."\n            _filedir -d\n       '
        " fi\n    else\n        while IFS='' read -r comp; do\n           "
        ' COMPREPLY+=("$comp")\n        done < <(compgen -W "${out}" -- "$cur")\n   '
        ' fi\n}\n\n__\x01R_handle_reply()\n{\n    __\x01R_debug "${FUNCNAME[0]}"\n   '
        " local comp\n    case $cur in\n        -*)\n            if [[ $(type -t"
        ' compopt) = "builtin" ]]; then\n                compopt -o nospace\n          '
        "  fi\n            local allflags\n            if [ ${#must_have_one_flag[@]}"
        ' -ne 0 ]; then\n                allflags=("${must_have_one_flag[@]}")\n       '
        '     else\n                allflags=("${flags[*]} ${two_word_flags[*]}")\n    '
        "        fi\n            while IFS='' read -r comp; do\n               "
        ' COMPREPLY+=("$comp")\n            done < <(compgen -W "${allflags[*]}" --'
        ' "$cur")\n            if [[ $(type -t compopt) = "builtin" ]]; then\n         '
        '       [[ "${COMPREPLY[0]}" == *= ]] || compopt +o nospace\n            fi\n\n'
        "            # complete after --flag=abc\n            if [[ $cur == *=* ]];"
        ' then\n                if [[ $(type -t compopt) = "builtin" ]]; then\n        '
        "            compopt +o nospace\n                fi\n\n                local"
        ' index flag\n                flag="${cur%=*}"\n               '
        ' __\x01R_index_of_word "${flag}" "${flags_with_completion[@]}"\n              '
        "  COMPREPLY=()\n                if [[ ${index} -ge 0 ]]; then\n               "
        '     PREFIX=""\n                    cur="${cur#*=}"\n                   '
        ' ${flags_completion[${index}]}\n                    if [ -n "${ZSH_VERSION:-}"'
        " ]; then\n                        # zsh completion needs --flag= prefix\n     "
        '                   eval "COMPREPLY=( \\"\\${COMPREPLY[@]/#/${flag}=}\\" )"\n  '
        "                  fi\n                fi\n            fi\n\n            if [["
        ' -z "${flag_parsing_disabled}" ]]; then\n                # If flag parsing is'
        " enabled, we have completed the flags and can return.\n                # If"
        " flag parsing is disabled, we may not know all (or any) of the flags, so we"
        " fallthrough\n                # to possibly call"
        " handle_go_custom_completion.\n                return 0;\n            fi\n    "
        "        ;;\n    esac\n\n    # check if we are handling a flag with special"
        ' work handling\n    local index\n    __\x01R_index_of_word "${prev}"'
        ' "${flags_with_completion[@]}"\n    if [[ ${index} -ge 0 ]]; then\n       '
        " ${flags_completion[${index}]}\n        return\n    fi\n\n    # we are parsing"
        " a flag and don't have a special handler, no completion\n    if [[ ${cur} !="
        ' "${words[cword]}" ]]; then\n        return\n    fi\n\n    local completions\n'
        '    completions=("${commands[@]}")\n    if [[ ${#must_have_one_noun[@]} -ne 0'
        ' ]]; then\n        completions+=("${must_have_one_noun[@]}")\n    elif [[ -n'
        ' "${has_completion_function}" ]]; then\n        # if a go completion function'
        " is provided, defer to that function\n       "
        " __\x01R_handle_go_custom_completion\n    fi\n    if [["
        " ${#must_have_one_flag[@]} -ne 0 ]]; then\n       "
        " completions+=(\"${must_have_one_flag[@]}\")\n    fi\n    while IFS='' read -r"
        ' comp; do\n        COMPREPLY+=("$comp")\n    done < <(compgen -W'
        ' "${completions[*]}" -- "$cur")\n\n    if [[ ${#COMPREPLY[@]} -eq 0 &&'
        " ${#noun_aliases[@]} -gt 0 && ${#must_have_one_noun[@]} -ne 0 ]]; then\n      "
        "  while IFS='' read -r comp; do\n            COMPREPLY+=(\"$comp\")\n       "
        ' done < <(compgen -W "${noun_aliases[*]}" -- "$cur")\n    fi\n\n    if [['
        " ${#COMPREPLY[@]} -eq 0 ]]; then\n        if declare -F __\x01R_custom_func"
        " >/dev/null; then\n            # try command name qualified custom func\n     "
        "       __\x01R_custom_func\n        else\n            # otherwise fall back to"
        " unqualified for compatibility\n            declare -F __custom_func"
        " >/dev/null && __custom_func\n        fi\n    fi\n\n    # available in"
        " bash-completion >= 2, not always present on macOS\n    if declare -F"
        " __ltrim_colon_completions >/dev/null; then\n        __ltrim_colon_completions"
        ' "$cur"\n    fi\n\n    # If there is only 1 completion and it is a flag with'
        " an = it will be completed\n    # but we don't want a space after the =\n   "
        ' if [[ "${#COMPREPLY[@]}" -eq "1" ]] && [[ $(type -t compopt) = "builtin" ]]'
        ' && [[ "${COMPREPLY[0]}" == --*= ]]; then\n       compopt -o nospace\n   '
        " fi\n}\n\n# The arguments should be in the form"
        ' "ext1|ext2|extn"\n__\x01R_handle_filename_extension_flag()\n{\n    local'
        ' ext="$1"\n    _filedir'
        ' "@(${ext})"\n}\n\n__\x01R_handle_subdirs_in_dir_flag()\n{\n    local'
        ' dir="$1"\n    pushd "${dir}" >/dev/null 2>&1 && _filedir -d && popd'
        " >/dev/null 2>&1 || return\n}\n\n__\x01R_handle_flag()\n{\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n\n    # if a command'
        " required a flag, and we found it, unset must_have_one_flag()\n    local"
        ' flagname=${words[c]}\n    local flagvalue=""\n    # if the word contained an'
        ' =\n    if [[ ${words[c]} == *"="* ]]; then\n        flagvalue=${flagname#*=}'
        " # take in as flagvalue after the =\n        flagname=${flagname%=*} # strip"
        ' everything after the =\n        flagname="${flagname}=" # but put the ='
        ' back\n    fi\n    __\x01R_debug "${FUNCNAME[0]}: looking for ${flagname}"\n  '
        '  if __\x01R_contains_word "${flagname}" "${must_have_one_flag[@]}"; then\n   '
        "     must_have_one_flag=()\n    fi\n\n    # if you set a flag which only"
        " applies to this command, don't show subcommands\n    if"
        ' __\x01R_contains_word "${flagname}" "${local_nonpersistent_flags[@]}"; then\n'
        "      commands=()\n    fi\n\n    # keep flag value with flagname as flaghash\n"
        "    # flaghash variable is an associative array which is only supported in"
        ' bash > 3.\n    if [[ -z "${BASH_VERSION:-}" || "${BASH_VERSINFO[0]:-}" -gt 3'
        ' ]]; then\n        if [ -n "${flagvalue}" ] ; then\n           '
        ' flaghash[${flagname}]=${flagvalue}\n        elif [ -n "${words[ $((c+1)) ]}"'
        " ] ; then\n            flaghash[${flagname}]=${words[ $((c+1)) ]}\n       "
        ' else\n            flaghash[${flagname}]="true" # pad "true" for bool flag\n  '
        "      fi\n    fi\n\n    # skip the argument to a two word flag\n    if [["
        ' ${words[c]} != *"="* ]] && __\x01R_contains_word "${words[c]}"'
        ' "${two_word_flags[@]}"; then\n        __\x01R_debug "${FUNCNAME[0]}: found a'
        ' flag ${words[c]}, skip the next argument"\n        c=$((c+1))\n        # if'
        " we are looking for a flags value, don't show commands\n        if [[ $c -eq"
        " $cword ]]; then\n            commands=()\n        fi\n    fi\n\n   "
        " c=$((c+1))\n\n}\n\n__\x01R_handle_noun()\n{\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n\n    if'
        ' __\x01R_contains_word "${words[c]}" "${must_have_one_noun[@]}"; then\n       '
        ' must_have_one_noun=()\n    elif __\x01R_contains_word "${words[c]}"'
        ' "${noun_aliases[@]}"; then\n        must_have_one_noun=()\n    fi\n\n   '
        ' nouns+=("${words[c]}")\n    c=$((c+1))\n}\n\n__\x01R_handle_command()\n{\n   '
        ' __\x01R_debug "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n\n    local'
        " next_command\n    if [[ -n ${last_command} ]]; then\n       "
        ' next_command="_${last_command}_${words[c]//:/__}"\n    else\n        if [[ $c'
        ' -eq 0 ]]; then\n            next_command="_\x01R_root_command"\n       '
        ' else\n            next_command="_${words[c]//:/__}"\n        fi\n    fi\n   '
        ' c=$((c+1))\n    __\x01R_debug "${FUNCNAME[0]}: looking for ${next_command}"\n'
        '    declare -F "$next_command" >/dev/null &&'
        " $next_command\n}\n\n__\x01R_handle_word()\n{\n    if [[ $c -ge $cword ]];"
        " then\n        __\x01R_handle_reply\n        return\n    fi\n    __\x01R_debug"
        ' "${FUNCNAME[0]}: c is $c words[c] is ${words[c]}"\n    if [[ "${words[c]}" =='
        " -* ]]; then\n        __\x01R_handle_flag\n    elif __\x01R_contains_word"
        ' "${words[c]}" "${commands[@]}"; then\n        __\x01R_handle_command\n   '
        " elif [[ $c -eq 0 ]]; then\n        __\x01R_handle_command\n    elif"
        ' __\x01R_contains_word "${words[c]}" "${command_aliases[@]}"; then\n        #'
        " aliashash variable is an associative array which is only supported in bash >"
        ' 3.\n        if [[ -z "${BASH_VERSION:-}" || "${BASH_VERSINFO[0]:-}" -gt 3 ]];'
        " then\n            words[c]=${aliashash[${words[c]}]}\n           "
        " __\x01R_handle_command\n        else\n            __\x01R_handle_noun\n      "
        "  fi\n    else\n        __\x01R_handle_noun\n    fi\n   "
        " __\x01R_handle_word\n}\n\n"
    )


def bash_v1_post() -> String:
    return (
        "__start_\x01F()\n{\n    local cur prev words cword split\n    declare -A"
        " flaghash 2>/dev/null || :\n    declare -A aliashash 2>/dev/null || :\n    if"
        " declare -F _init_completion >/dev/null 2>&1; then\n        _init_completion"
        ' -s || return\n    else\n        __\x01F_init_completion -n "=" || return\n   '
        " fi\n\n    local c=0\n    local flag_parsing_disabled=\n    local flags=()\n  "
        "  local two_word_flags=()\n    local local_nonpersistent_flags=()\n    local"
        " flags_with_completion=()\n    local flags_completion=()\n    local"
        ' commands=("\x01F")\n    local command_aliases=()\n    local'
        " must_have_one_flag=()\n    local must_have_one_noun=()\n    local"
        ' has_completion_function=""\n    local last_command=""\n    local nouns=()\n  '
        "  local noun_aliases=()\n\n    __\x01F_handle_word\n}\n\nif [[ $(type -t"
        ' compopt) = "builtin" ]]; then\n    complete -o default -F __start_\x01F'
        " \x01F\nelse\n    complete -o default -o nospace -F __start_\x01F"
        " \x01F\nfi\n\n# ex: ts=4 sw=4 et filetype=sh\n"
    )
