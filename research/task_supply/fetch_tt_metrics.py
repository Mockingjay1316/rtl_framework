#!/usr/bin/env python3
"""Fetch per-project hardening artifacts (stats/metrics.csv, stats/synthesis-stats.txt,
commit_id.json, info.yaml) for Tiny Tapeout sky130 digital projects from the shuttle repos.

usage: fetch_tt_metrics.py <tinytapeout-index/index dir> <out dir> [shuttle ...]
"""
import json, os, sys, urllib.request, concurrent.futures as cf

idx_dir, out = sys.argv[1], sys.argv[2]
want = set(sys.argv[3:])
FILES = ["stats/metrics.csv", "stats/synthesis-stats.txt", "commit_id.json", "info.yaml"]
idx = json.load(open(os.path.join(idx_dir, "index.json")))
jobs = []
for s in idx["shuttles"]:
    sid = s["id"]
    if not str(s.get("pdk", "")).startswith("sky130"):
        continue
    if want and sid not in want:
        continue
    p = os.path.join(idx_dir, sid + ".json")
    if not os.path.exists(p):
        continue
    d = json.load(open(p))
    repo = d["repo"].replace("https://github.com/", "")
    for pr in d["projects"]:
        if pr.get("type", "project") != "project" or pr.get("analog_pins"):
            continue
        for f in FILES:
            url = f"https://raw.githubusercontent.com/{repo}/{d['commit']}/projects/{pr['macro']}/{f}"
            dst = os.path.join(out, sid, pr["macro"], f)
            jobs.append((url, dst))

def get(job):
    url, dst = job
    if os.path.exists(dst) or os.path.exists(dst + ".404"):
        return "cached"
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    for attempt in range(3):
        try:
            with urllib.request.urlopen(url, timeout=30) as r:
                data = r.read()
            open(dst, "wb").write(data)
            return "ok"
        except urllib.error.HTTPError as e:
            if e.code == 404:
                open(dst + ".404", "w").close()
                return "404"
        except Exception:
            pass
    return "err"

from collections import Counter
c = Counter()
with cf.ThreadPoolExecutor(16) as ex:
    for i, r in enumerate(ex.map(get, jobs)):
        c[r] += 1
        if i % 1000 == 0:
            print(i, len(jobs), dict(c), flush=True)
print("done", dict(c))
