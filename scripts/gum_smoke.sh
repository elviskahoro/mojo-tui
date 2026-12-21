#!/usr/bin/env bash
# Smoke test for cmd/gum. Run inside the sandbox: pixi run bash scripts/gum_smoke.sh
set -u
mkdir -p build && ln -sfn ../src build/tui
mojo build -I build -I . cmd/gum/main.mojo -o build/gum || { echo "FAIL build"; exit 1; }
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got [$2] want [$3]"; fail=1; }; }
check version "$(build/gum version)" "gum version 0.1.0"
check input "$(printf 'bob\r' | build/gum input 2>/dev/null)" "bob"
printf '\r' | build/gum confirm x 2>/dev/null; check confirm-default $? 0
printf 'n\r' | build/gum confirm x 2>/dev/null; check confirm-no $? 1
printf '\r' | build/gum confirm --default=false x 2>/dev/null; check confirm-default-false $? 1
check join "$(build/gum join A B)" "AB"
check choose "$(printf '\r' | build/gum choose a b c 2>/dev/null)" "a"
check filter "$(printf "apple\nbanana\ncherry\n" | build/gum filter --value=ban)" "banana"
check table-rows "$(printf "a,b\n1,2\n" | build/gum table | wc -l)" "5"
check log "$(build/gum log hello a 1)" "hello a=1"
check log-level "$(build/gum log --level=info hi | sed 's/\x1b\[[0-9;]*m//g')" "INFO  hi"
check choose-multi "$(( printf x; sleep .3; printf '\033[B'; sleep .3; printf x; sleep .3; printf '\r' ) | build/gum choose --no-limit a b c 2>/dev/null | tr '\n' ' ')" "a b "
build/gum spin --title t -- true >/dev/null; check spin-ok $? 0
build/gum spin --title t -- sh -c "exit 3" >/dev/null; check spin-rc $? 3
check spin-out "$(build/gum spin --show-output -- echo hi | tail -1)" "hi"
check format "$(build/gum format 'a **b** `c`' | cat -v)" "a ^[[1mb^[[0m ^[[7mc^[[0m"
check choose-selected "$(printf '\r' | build/gum choose --no-limit --selected=b a b c 2>/dev/null)" "b"
check choose-limit "$(( printf x; sleep .3; printf '\033[B'; sleep .3; printf x; sleep .3; printf '\r' ) | build/gum choose --limit 2 a b c 2>/dev/null | tr '\n' ' ')" "a b "
check input-value "$(printf 'x\r' | build/gum input --value=ab 2>/dev/null)" "abx"
check input-charlimit "$(printf 'abcdef\r' | build/gum input --char-limit=3 2>/dev/null)" "abc"
d=$(mktemp -d); touch $d/aa $d/bb
check file "$(( printf '\r'; sleep .4; printf '\r' ) | build/gum file $d 2>/dev/null)" "$d/aa"
check filter-tty "$(GUM_STDIN=$'apple\nbanana\ncherry\n' python3 scripts/gum_pty.py 'ch\r' -- build/gum filter)" "cherry"
check choose-stdin "$(GUM_STDIN=$'x\ny\n' python3 scripts/gum_pty.py '\033[B\r' -- build/gum choose)" "y"
check pager-pipe "$(printf 'a\nb\n' | build/gum pager)" "$(printf 'a\nb')"
check pager-tty "$(GUM_PTY_SCREEN=1 GUM_STDIN=$(seq 1 100) python3 scripts/gum_pty.py 'Gq' -- build/gum pager | grep -c '100')" "2"
check choose-height "$(printf '\r' | build/gum choose --height=3 a b c d e 2>/dev/null)" "a"
check input-width "$(printf 'hi\r' | build/gum input --width=20 2>/dev/null)" "hi"
python3 scripts/gum_pty.py "" -- build/gum spin --title t -- sh -c "sleep 0.5; exit 4" >/dev/null; GUM_PTY_SCREEN=1 python3 scripts/gum_pty.py "" -- build/gum spin --title working -- sleep 1 | grep -q working; check spin-anim $? 0
check spin-anim-rc "$(python3 scripts/gum_pty.py '' -- sh -c 'build/gum spin -- sh -c "exit 4"; echo rc=$?')" "rc=4"
check help-usage "$(build/gum input --help | grep -c 'Maximum value length')" "1"
check style-height "$(build/gum style --height 3 hi | wc -l)" "3"
check style-border-bg "$(build/gum style --border normal --border-background 1 hi | wc -l)" "3"
check completion "$(build/gum completion bash | head -1 | cut -c1-20)" "# bash completion V2"
check man "$(build/gum man | head -1 | cut -c1-8)" ".TH GUM "
check env-flag "$(GUM_LOG_LEVEL=info build/gum log hi | sed 's/\x1b\[[0-9;]*m//g')" "INFO  hi"
check env-bool "$(GUM_JOIN_VERTICAL=true build/gum join A B | wc -l)" "2"
( sleep 3 ) | build/gum input --timeout=1s >/dev/null 2>&1; check timeout-rc $? 124
check write-submit "$(printf 'hi\r' | build/gum write 2>/dev/null)" "hi"
check write-value-submit "$(( printf x; sleep .3; printf '\r' ) | build/gum write --value=ab 2>/dev/null)" "abx"
check write-multiline "$(( printf a; sleep .3; printf '\n'; sleep .3; printf b; sleep .3; printf '\r' ) | build/gum write 2>/dev/null | wc -l)" "2"
check filter-one "$(printf 'solo\n' | build/gum filter --select-if-one)" "solo"
check filter-one-match "$(printf 'apple\nbanana\n' | build/gum filter --select-if-one --value=ban)" "banana"
h=$(mktemp -d); touch $h/.hid $h/zz
check file-hidden "$(( printf '\r'; sleep .4; printf '\r' ) | build/gum file --all $h 2>/dev/null)" "$h/.hid"
check file-nohidden "$(( printf '\r'; sleep .4; printf '\r' ) | build/gum file $h 2>/dev/null)" "$h/zz"
check fmt-template "$(build/gum format --type=template 'a {{ Bold "b" }} c' | cat -v)" "a ^[[1mb^[[0m c"
check fmt-emoji "$(build/gum format --type=emoji 'go :rocket:')" "go 🚀"
check log-prefix "$(build/gum log --prefix=app hi)" "app: hi"
check log-prefix-level "$(build/gum log --level=warn --prefix=app hi | sed 's/\x1b\[[0-9;]*m//g')" "WARN  app: hi"
GUM_STDIN=$(seq 1 50) python3 scripts/gum_pty.py '' -- sh -c 'build/gum pager --timeout=1s >/dev/null; echo rc=$?' | grep -q rc=124; check pager-timeout $? 0
check pad-1 "$(build/gum style --padding 1 hi | wc -l)" "3"
check pad-2 "$(build/gum style --padding "0 2" hi | head -1)" "  hi  "
check pad-4 "$(build/gum style --padding "1 0 0 3" hi | sed -n 2p)" "   hi"
check margin-2 "$(build/gum style --margin "1 1" hi | wc -l)" "3"
check log-json "$(build/gum log --formatter=json --level=info hi k v | sed 's/"time":"[^"]*",\?//')" '{"level":"info","msg":"hi","k":"v"}'
check log-time "$(build/gum log --time=kitchen hi | grep -cE '^[0-9]{1,2}:[0-9]{2}(AM|PM) hi$')" "1"
exit $fail
