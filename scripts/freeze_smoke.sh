#!/usr/bin/env bash
# Smoke test for cmd/freeze. Run inside the sandbox: pixi run bash scripts/freeze_smoke.sh
set -u
mkdir -p build && ln -sfn ../src build/tui
mojo build -I build -I . cmd/freeze/main.mojo -o build/freeze || { echo "FAIL build"; exit 1; }
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got [$2] want [$3]"; fail=1; }; }

d=$(mktemp -d)
printf 'package main\n\nfunc main() { println("hi") }\n' > $d/main.go
check file-stdout "$(build/freeze -o - $d/main.go | head -1)" '<?xml version="1.0" encoding="UTF-8"?>'
printf 'def f():\n    return 42\n' > $d/x.py
build/freeze -o $d/out.svg $d/x.py >/dev/null
check wrote-file "$(test -s $d/out.svg && echo ok)" "ok"
check wrote-msg "$(build/freeze -o $d/out2.svg $d/x.py | grep -c WROTE)" "1"
check stdin "$(printf 'echo hi\n' | build/freeze -o - - --language=shell | grep -c 'echo')" "1"
build/freeze -o - --theme=dracula $d/main.go | grep -q '#FF79C6'; check theme-dracula $? 0
check window-circles "$(build/freeze -o - --window $d/main.go | grep -c '<circle')" "3"
build/freeze -o - --show-line-numbers $d/main.go | grep -q '#777777'; check line-numbers $? 0
check lines-cut "$(build/freeze -o - --lines=3,3 $d/main.go | grep -c 'println')" "1"
check lines-cut-out "$(build/freeze -o - --lines=3,3 $d/main.go | grep -c 'package main')" "0"
check wrap "$(build/freeze -o - -w 5 $d/main.go | grep -c 'packa')" "1"
check execute "$(build/freeze -o - -x 'echo captured' | grep -c captured)" "1"
build/freeze -o $d/x.png $d/main.go >/dev/null 2>&1; check png-rejected $? 1
build/freeze $d/missing.go >/dev/null 2>&1; check missing-file $? 1
check help "$(build/freeze --help | grep -c 'Beautiful code screenshots')" "1"
check version "$(build/freeze --version | head -1 | cut -c1-6)" "freeze"
frz=$(pwd)/build/freeze
check default-named "$(cd $d && $frz main.go >/dev/null && ls main.svg 2>/dev/null | wc -l | tr -d ' ')" "1"
exit $fail
