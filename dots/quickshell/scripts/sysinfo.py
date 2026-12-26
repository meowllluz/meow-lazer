#!/usr/bin/env python3
"""One line of system counters per 2 s for the dots shell bar.

Fields (space separated):
  ramUsedPct ramTotalGiB ramUsedGiB cpuPct gpuTemp vramUsedMiB vramTotalMiB batPct batStatus
batStatus is "-" when there is no battery (desktop), "chg" when charging, "full" or "dis" otherwise.
Missing sources print 0 / "-".
"""
import glob
import os
import subprocess
import time


def mem():
    total = avail = 0
    try:
        with open("/proc/meminfo") as f:
            for l in f:
                if l.startswith("MemTotal:"):
                    total = int(l.split()[1])
                elif l.startswith("MemAvailable:"):
                    avail = int(l.split()[1])
    except OSError:
        pass
    return total, avail


def cpu():
    try:
        with open("/proc/stat") as f:
            v = [int(x) for x in f.readline().split()[1:]]
    except (OSError, ValueError):
        return 0, None
    idle = v[3] + (v[4] if len(v) > 4 else 0)
    return sum(v), idle


def gpu():
    try:
        out = subprocess.run(
            ["nvidia-smi", "--query-gpu=temperature.gpu,memory.used,memory.total",
             "--format=csv,noheader,nounits"],
            capture_output=True, text=True, timeout=2).stdout.strip().splitlines()[0]
        t, used, total = [x.strip() for x in out.split(",")]
        return round(float(t)), int(used), int(total)
    except Exception:
        return 0, 0, 0


def bat():
    for d in sorted(glob.glob("/sys/class/power_supply/*")):
        try:
            if open(os.path.join(d, "type")).read().strip() != "Battery":
                continue
            pct = int(open(os.path.join(d, "capacity")).read().strip())
            st = open(os.path.join(d, "status")).read().strip().lower()
            st = "chg" if st == "charging" else ("full" if st == "full" else "dis")
            return pct, st
        except OSError:
            continue
    return 0, "-"


def main():
    p_total, p_idle = cpu()
    while True:
        time.sleep(1.0)
        c_total, c_idle = cpu()
        dt = c_total - p_total
        di = c_idle - p_idle
        p_total, p_idle = c_total, c_idle
        cpu_pct = 0 if dt <= 0 else max(0, min(100, round(100 * (dt - di) / dt)))

        total, avail = mem()
        used = total - avail
        t, vu, vt = gpu()
        bp, bs = bat()
        print("%d %.1f %.1f %d %d %d %d %d %s" % (
            round(100 * used / total) if total else 0,
            total / 1048576.0,
            used / 1048576.0,
            cpu_pct, t, vu, vt, bp, bs), flush=True)


if __name__ == "__main__":
    main()
