#!/usr/bin/env python3
"""Streams compositor state the bar and the wallpaper layer need, as short lines:

    ws>>id,id,...|activeId      workspaces and the active one
    fullscreen>>0|1             active window is fullscreen/maximized
    layout>>code                 keyboard layout code (us, ru, ...)

Uses hyprctl snapshots + the Hyprland socket2 event stream. Exits quietly when there is
no Hyprland session (other compositors: niri / sway are handled by State through their CLIs
for switching, the workspace list falls back to 1..4).
"""
import json
import os
import socket
import subprocess
import sys
import time

LAYOUTS = {
    "russian": "ru",
    "english": "en",
    "ukrainian": "uk",
    "german": "de",
    "french": "fr",
    "spanish": "es",
    "japanese": "ja",
    "polish": "pl",
    "czech": "cs",
    "italian": "it",
    "portuguese": "pt",
    "chinese": "zh",
    "korean": "ko",
}


def hyprctl(args):
    try:
        r = subprocess.run(["hyprctl"] + args, capture_output=True, text=True, timeout=2)
        return r.stdout
    except Exception:
        return ""


def emit_ws():
    try:
        ws = json.loads(hyprctl(["-j", "workspaces"]) or "[]")
    except Exception:
        ws = []
    try:
        aw = json.loads(hyprctl(["-j", "activeworkspace"]) or "{}")
    except Exception:
        aw = {}
    ids = sorted({int(w.get("id", 0)) for w in ws if int(w.get("id", 0)) > 0})
    print("ws>>" + ",".join(str(i) for i in ids) + "|" + str(int(aw.get("id", 0) or 0)), flush=True)


def emit_fs():
    try:
        w = json.loads(hyprctl(["-j", "activewindow"]) or "{}")
    except Exception:
        w = {}
    print("fullscreen>>" + ("1" if int(w.get("fullscreen", 0) or 0) > 0 else "0"), flush=True)


def emit_layout(payload):
    kb, _, desc = payload.partition(",")
    d = desc.lower()
    code = ""
    for name, short in LAYOUTS.items():
        if name in d:
            code = short
            break
    if not code:
        code = (kb or desc or "").strip().lower()[:2]
    if code:
        print("layout>>" + code, flush=True)


def main():
    rt = os.environ.get("XDG_RUNTIME_DIR")
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if not rt or not sig:
        return
    path = os.path.join(rt, "hypr", sig, ".socket2.sock")
    ws_events = {"workspace", "workspacev2", "createworkspace", "createworkspacev2",
                 "destroyworkspace", "destroyworkspacev2", "moveworkspace", "moveworkspacev2",
                 "renameworkspace", "focusedmon", "focusedmonv2", "moveworkspacev2"}
    fs_events = {"fullscreen", "activewindow", "activewindowv2", "closewindow", "openwindow",
                 "movewindow", "windowtitlev2", "minimize", "restore"}
    while True:
        try:
            s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s.connect(path)
            emit_ws()
            emit_fs()
            buf = b""
            while True:
                data = s.recv(4096)
                if not data:
                    break
                buf += data
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    line = line.decode(errors="replace")
                    ev, _, payload = line.partition(">>")
                    if ev in ws_events:
                        emit_ws()
                    elif ev == "fullscreen":
                        emit_fs()
                    elif ev in fs_events:
                        emit_fs()
                    elif ev == "activelayout":
                        emit_layout(payload)
            s.close()
        except Exception:
            if not os.path.exists(path):
                return
            time.sleep(1)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
