#!/usr/bin/env python3
"""Run a command under a pty, feed keys, print its stdout. Usage:
gum_pty.py KEYS -- cmd args...   (stdin data via GUM_STDIN env)"""
import os, pty, re, sys, time, select
keys = sys.argv[1].encode().decode("unicode_escape").encode("latin1")
cmd = sys.argv[3:]
data = os.environ.get("GUM_STDIN", "").encode()
r, w = os.pipe()
out_r, out_w = os.pipe()
pid, fd = pty.fork()
if pid == 0:
    os.dup2(r, 0); os.dup2(out_w, 1)
    os.execvp(cmd[0], cmd)
os.write(w, data); os.close(w)
time.sleep(1.0)
for tok in re.findall(rb"\x1b\[[0-9;]*[A-Za-z]|.", keys, re.S):
    os.write(fd, tok); time.sleep(0.15)
os.close(out_w)
res = b""
screen = b""
end = time.time() + 5
while time.time() < end:
    rl, _, _ = select.select([out_r, fd], [], [], 0.3)
    if out_r in rl:
        c = os.read(out_r, 4096)
        if not c: break
        res += c
    if fd in rl:
        try: screen += os.read(fd, 4096)
        except OSError: pass
while True:
    rl, _, _ = select.select([fd], [], [], 0.3)
    if not rl: break
    try:
        c = os.read(fd, 4096)
    except OSError:
        break
    if not c: break
    screen += c
sys.stdout.write((screen if os.environ.get("GUM_PTY_SCREEN") else res).decode(errors="replace"))
