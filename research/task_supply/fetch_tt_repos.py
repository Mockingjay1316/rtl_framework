#!/usr/bin/env python3
"""For each TT project (from analyze_tt.py csv), fetch src/config.json, test/test.py, test/Makefile
from the project's own GitHub repo at the submitted commit (raw.githubusercontent.com).
usage: fetch_tt_repos.py <projects.csv> <out dir>"""
import csv, os, sys, urllib.request, concurrent.futures as cf
from collections import Counter
rows = list(csv.DictReader(open(sys.argv[1]))); out = sys.argv[2]
FILES = ["src/config.json", "test/test.py", "test/Makefile", "test/tb.v", "LICENSE"]
jobs = []
for r in rows:
    if not r["repo"].startswith("https://github.com/") or not r["commit"]:
        continue
    repo = r["repo"].replace("https://github.com/", "").rstrip("/").removesuffix(".git")
    for f in FILES:
        jobs.append((f"https://raw.githubusercontent.com/{repo}/{r['commit']}/{f}", os.path.join(out, r["shuttle"], r["macro"], f)))
def get(job):
    url, dst = job
    if os.path.exists(dst) or os.path.exists(dst + ".404"): return "cached"
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    for _ in range(3):
        try:
            with urllib.request.urlopen(url, timeout=30) as r: data = r.read()
            open(dst, "wb").write(data); return "ok"
        except urllib.error.HTTPError as e:
            if e.code == 404: open(dst + ".404", "w").close(); return "404"
        except Exception: pass
    return "err"
c = Counter()
with cf.ThreadPoolExecutor(16) as ex:
    for i, r in enumerate(ex.map(get, jobs)):
        c[r] += 1
        if i % 2000 == 0: print(i, len(jobs), dict(c), flush=True)
print("done", dict(c))
