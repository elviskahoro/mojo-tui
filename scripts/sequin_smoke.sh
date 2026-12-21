#!/usr/bin/env bash
# Smoke test for cmd/sequin. Run inside the sandbox: pixi run bash scripts/sequin_smoke.sh
set -u
mkdir -p build && ln -sfn ../src build/tui
mojo build -I build -I . cmd/sequin/main.mojo -o build/sequin || { echo "FAIL build"; exit 1; }
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got [$2] want [$3]"; fail=1; }; }
check sgr "$(printf '\033[1;31mhi' | build/sequin | grep -c 'Bold')" "1"
check cursor "$(printf '\033[5A' | build/sequin | grep -c 'Cursor up 5')" "1"
check title "$(printf '\033]2;hello\a' | build/sequin | grep -c 'Set window title to')" "1"
check text "$(printf 'plain' | build/sequin)" "Text plain"
check raw "$(printf '\033[31mx' | build/sequin -r)" '\x1b[31mx'
check exec "$(build/sequin -- printf '\033[32mgreen' | grep -c 'ANSI foreground color: Green')" "1"
check version "$(build/sequin --version | head -1 | cut -c1-6)" "sequin"
exit $fail
