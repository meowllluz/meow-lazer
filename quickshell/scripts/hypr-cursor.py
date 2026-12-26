#!/usr/bin/env python3
"""Print the Hyprland cursor position ("X Y") whenever it changes.

Used by the wallpaper layer for the osu!-style parallax (ParallaxContainer) without shelling
out to hyprctl 30 times a second: one small process, one unix socket round trip per poll.
Exits quietly when there is no Hyprland session (the wallpaper then stays still).
"""
import os
import socket
import sys
import time

rt = os.environ.get("XDG_RUNTIME_DIR")
sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
if not rt or not sig:
    sys.exit(0)

path = os.path.join(rt, "hypr", sig, ".socket.sock")
last = None
fail = 0

while True:
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(0.3)
        s.connect(path)
        s.sendall(b"cursorpos")
        data = b""
        while True:
            try:
                chunk = s.recv(256)
            except socket.timeout:
                break
            if not chunk:
                break
            data += chunk
        s.close()
        pos = data.decode(errors="replace").strip()
        fail = 0
        if pos and "," in pos and pos != last:
            last = pos
            print(pos.replace(",", " "), flush=True)
    except Exception:
        fail += 1
        if fail > 20:
            # hyprland went away: back off, keep waiting for it to come back
            time.sleep(2)
            fail = 0
    time.sleep(0.03)
