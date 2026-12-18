pixi run mojo build -I build -I . --emit llvm -o /dev/null tests/test_w12_poll.mojo 2>&1 | grep -B3 -A6 "conflicting" | head -30
