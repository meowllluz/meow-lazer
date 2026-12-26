#!/usr/bin/env python3
"""Runs cava (raw 16-bit mono output) and prints one line per frame for the visualizer widget:

    v>>a b c ...        (a, b, ... = bar levels 0..100)

Usage: cava-bridge.py <bars>
The cava config is generated in a private temp file; input is the PipeWire default sink
(method = pipewire), so it reacts to whatever is playing system-wide.
"""
import os
import struct
import subprocess
import sys
import tempfile

BARS = max(4, min(128, int(sys.argv[1]) if len(sys.argv) > 1 else 32))

CFG = f"""[general]
bars = {BARS}
framerate = 30
sensitivity = 100

[input]
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = binary
bit_format = 16bit
channels = mono
"""


def main():
    fd, path = tempfile.mkstemp(prefix="meow-lazer-cava-", suffix=".cfg")
    with os.fdopen(fd, "w") as f:
        f.write(CFG)
    frame = BARS * 2
    try:
        while True:
            try:
                p = subprocess.Popen(["cava", "-p", path], stdout=subprocess.PIPE,
                                     stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
            except FileNotFoundError:
                print("no cava installed", file=sys.stderr)
                return
            buf = b""
            while True:
                chunk = p.stdout.read(frame)
                if not chunk or len(chunk) < frame:
                    break
                buf = chunk
                vals = struct.unpack("<" + "H" * BARS, buf)
                out = " ".join(str(min(100, int(v / 655.35))) for v in vals)
                print("v>>" + out, flush=True)
            p.wait()
    except KeyboardInterrupt:
        pass
    finally:
        try:
            os.unlink(path)
        except OSError:
            pass


if __name__ == "__main__":
    main()
