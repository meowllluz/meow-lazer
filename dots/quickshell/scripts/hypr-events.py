#!/usr/bin/env python3
"""Stream Hyprland IPC events (socket2) line by line.

Currently only the keyboard layout matters for the shell: the shell reads the
"activelayout>>keyboard,Layout name" events and shows its layout OSD.
Exits quietly when there is no Hyprland session.
"""
import os
import socket
import sys
import time

rt = os.environ.get("XDG_RUNTIME_DIR")
sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
if not rt or not sig:
    sys.exit(0)

path = os.path.join(rt, "hypr", sig, ".socket2.sock")
while True:
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.connect(path)
        buf = b""
        while True:
            data = s.recv(4096)
            if not data:
                break
            buf += data
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                print(line.decode(errors="replace"), flush=True)
        s.close()
    except Exception:
        time.sleep(1)
