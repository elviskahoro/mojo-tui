mkdir -p build && ln -sfn ../src build/tui
one() { pixi run mojo build -I build -I . --emit llvm -o /dev/null "$1" 2>&1 | grep -qE "conflicting signature|LowerToLLVM" && echo "FAIL $1"; }
export -f one
ls tests/test_*.mojo cmd/*/main.mojo | xargs -P 8 -I{} bash -c 'one {}' 2>&1 | sort
