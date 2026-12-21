#!/usr/bin/env bash
# Smoke test for cmd/pop. Run inside the sandbox: pixi run bash scripts/pop_smoke.sh
set -u
mkdir -p build && ln -sfn ../src build/tui
mojo build -I build -I . cmd/pop/main.mojo -o build/pop || { echo "FAIL build"; exit 1; }
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got [$2] want [$3]"; fail=1; }; }
export POP_SMTP_HOST=smtp.example.com POP_SMTP_USERNAME=me@example.com POP_SMTP_PASSWORD=secret POP_FROM=me@example.com
check preview-mime "$(build/pop --preview --to you@example.com --subject Hello --body 'Hi there' | grep -c 'Subject: Hello')" "1"
check preview-from "$(build/pop --preview --to you@example.com --subject S --body B | grep -c 'From: me@example.com')" "1"
check preview-html "$(build/pop --preview --to you@example.com --subject S --body 'Hi **there**' | grep -c '<strong>there</strong>')" "1"
d=$(mktemp -d); printf 'PDF!' > $d/a.pdf
check attach "$(build/pop --preview --to you@example.com --subject S --body B -a $d/a.pdf | grep -c 'filename="a.pdf"')" "1"
check stdin-body "$(printf 'from stdin\n' | build/pop --preview --to you@example.com --subject S | grep -c 'from stdin')" "2"
check both-methods "$(RESEND_API_KEY=re_x build/pop --to you@example.com --subject S --body B >/dev/null 2>&1; echo $?)" "1"
check no-method-env "$(env -u POP_SMTP_HOST -u POP_SMTP_USERNAME -u POP_SMTP_PASSWORD -u RESEND_API_KEY build/pop --to you@example.com --subject S --body B --preview >/dev/null 2>&1; echo $?)" "1"
check help "$(build/pop --help | grep -c 'Send emails from your terminal')" "1"
check version "$(build/pop --version | head -1 | cut -c1-3)" "pop"
exit $fail
