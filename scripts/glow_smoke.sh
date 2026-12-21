#!/usr/bin/env bash
# Smoke test for cmd/glow. Run inside the sandbox: pixi run bash scripts/glow_smoke.sh
set -u
mkdir -p build && ln -sfn ../src build/tui
mojo build -I build -I . cmd/glow/main.mojo -o build/glow || { echo "FAIL build"; exit 1; }
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got [$2] want [$3]"; fail=1; }; }
strip() { sed 's/\x1b\[[0-9;]*m//g'; }

d=$(mktemp -d)
printf '# Title\n\nHello **world** and `code`.\n\n- one\n- two\n' > $d/doc.md
printf -- '---\ntitle: fm\n---\n# After\n\nBody text.\n' > $d/fm.md
printf 'x := 1\n' > $d/main.go
mkdir -p $d/sub
printf '# Sub Doc\n\nSub body.\n' > $d/sub/deep.md
printf 'hidden\n' > $d/.secret.md

out=$(build/glow $d/doc.md --style=notty --width=0)
check file-title "$(printf '%s' "$out" | strip | grep -c Title)" "1"
check file-bold "$(printf '%s' "$out" | grep -c 'world')" "1"
check frontmatter "$(build/glow $d/fm.md --style=notty --width=0 | strip | grep -cE 'After|title: fm')" "1"
check code-file "$(build/glow $d/main.go --style=notty --width=0 | strip | grep -c 'x := 1')" "1"
check stdin "$(printf '# Via Stdin\n' | build/glow --style=notty | strip | grep -c 'Via Stdin')" "1"
check dash-stdin "$(printf '# Dash\n' | build/glow - --style=notty | strip | grep -c Dash)" "1"
check preserve-off "$(printf 'one\ntwo\n' | build/glow --style=notty --width=0 | strip | tr '\n' ' ' | grep -c 'one two')" "1"
check preserve-on "$(printf 'one\ntwo\n' | build/glow -n --style=notty --width=0 | strip | grep -c '^  one$')" "1"
build/glow $d/doc.md --style=nope >/dev/null 2>&1; check bad-style $? 1
build/glow --pager --tui $d/doc.md >/dev/null 2>&1; check pager-tui-conflict $? 1
check dir-list "$(build/glow $d | sort | tr '\n' ' ')" "$d/doc.md $d/fm.md $d/sub/deep.md "
check dir-list-all "$(build/glow --all $d | grep -c secret.md)" "1"
check pager-flag "$(PAGER=cat build/glow --pager $d/doc.md --style=notty | strip | grep -c Title)" "1"
check help "$(build/glow --help | grep -c 'with pizzazz')" "1"
check version "$(build/glow --version | head -1 | cut -c1-4)" "glow"
GUM_PTY_SCREEN=1 python3 scripts/gum_pty.py 'Gq' -- build/glow --tui $d/doc.md | grep -q Title; check tui-pager $? 0
GUM_PTY_SCREEN=1 python3 scripts/gum_pty.py '/two\rq' -- build/glow --tui $d/doc.md | grep -q '100%'; check tui-search-bottom $? 0
exit $fail
