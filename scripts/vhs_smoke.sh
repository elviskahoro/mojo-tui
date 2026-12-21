#!/usr/bin/env bash
# Smoke test for cmd/vhs. Run inside the sandbox: pixi run bash scripts/vhs_smoke.sh
set -u
mkdir -p build && ln -sfn ../src build/tui
mojo build -I build -I . cmd/vhs/main.mojo -o build/vhs || { echo "FAIL build"; exit 1; }
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got [$2] want [$3]"; fail=1; }; }
d=$(mktemp -d)
cat > $d/demo.tape <<TAPE
Output "$d/demo.svg"
Set Width 800
Set Height 400
Set FontSize 22
Type "echo hello-vhs"
Sleep 200ms
Enter
Sleep 300ms
TAPE
build/vhs -q $d/demo.tape 2>$d/err; check run $? 0
check svg-exists "$(test -s $d/demo.svg && echo ok)" "ok"
grep -q 'hello-vhs' $d/demo.svg; check svg-content $? 0
build/vhs -q -o $d/page.html $d/demo.tape 2>>$d/err; check html-run $? 0
grep -q '<pre>' $d/page.html; check html-frames $? 0
check themes "$(build/vhs themes | head -1)" "default"
check themes-md "$(build/vhs themes --markdown | head -1)" "- default"
build/vhs $d/demo.gif >/dev/null 2>&1; check gif-rejected $? 1
build/vhs -p $d/demo.tape >/dev/null 2>&1; check publish-rejected $? 1
build/vhs /nonexistent/nope.tape >/dev/null 2>&1; check missing $? 1
printf 'Output "%s/stdin.svg"\nType "echo stdin-ok"\nEnter\nSleep 200ms\n' $d | build/vhs -q -; check stdin "$(test -s $d/stdin.svg && echo ok)" "ok"
check help "$(build/vhs --help | grep -c 'tape file')" "1"
check version "$(build/vhs --version | head -1 | cut -c1-3)" "vhs"
exit $fail
