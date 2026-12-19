#!/usr/bin/env python3
"""Join TT metrics csv with per-repo files: config.json clock/customization, test quality, license.
usage: analyze_tt_repos.py <projects.csv> <tt_repos dir> <template config.json> <template test.py> <out csv>"""
import csv, json, os, re, sys
from collections import Counter
rows = list(csv.DictReader(open(sys.argv[1]))); base = sys.argv[2]
tmpl = {k: v for k, v in json.load(open(sys.argv[3])).items() if k != "//"}
tmpl_test = open(sys.argv[4]).read()
def lic(t):
    t = t[:3000].lower()
    for k, n in [("apache license", "Apache-2.0"), ("mit license", "MIT"), ("permission is hereby granted, free of charge", "MIT"),
                 ("bsd 3-clause", "BSD-3"), ("redistribution and use in source and binary", "BSD"), ("gnu general public license", "GPL"),
                 ("gnu lesser general", "LGPL"), ("cern open hardware", "CERN-OHL"), ("solderpad", "Solderpad"), ("unlicense", "Unlicense"),
                 ("creative commons", "CC"), ("mozilla public", "MPL"), ("isc license", "ISC")]:
        if k in t: return n
    return "other"
out = []
for r in rows:
    d = os.path.join(base, r["shuttle"], r["macro"])
    p = lambda f: os.path.join(d, f)
    accessible = os.path.exists(p("test/Makefile")) or os.path.exists(p("src/config.json")) or os.path.exists(p("LICENSE"))
    cfg = None
    if os.path.exists(p("src/config.json")):
        try:
            txt = open(p("src/config.json")).read()
            cfg = {k: v for k, v in json.loads(txt).items() if k != "//"}
        except Exception:
            cfg = None
    period = cfg.get("CLOCK_PERIOD") if cfg else None
    changed = sorted(k for k in (cfg or {}) if k in tmpl and cfg[k] != tmpl[k]) if cfg else []
    added = sorted(k for k in (cfg or {}) if k not in tmpl) if cfg else []
    tt = open(p("test/test.py"), errors="replace").read() if os.path.exists(p("test/test.py")) else ""
    n_assert = len(re.findall(r"\bassert\b", tt))
    is_tmpl = bool(tt) and (tt.strip() == tmpl_test.strip() or ("uo_out.value == 50" in tt and n_assert <= 1))
    test_kind = "none" if not tt else ("template" if is_tmpl else ("custom" if n_assert >= 2 or len(tt) > 2500 else "minimal"))
    lic_name = lic(open(p("LICENSE"), errors="replace").read()) if os.path.exists(p("LICENSE")) else "missing"
    r2 = dict(r); r2.update(accessible=int(accessible), cfg_clock_period=period, cfg_changed=";".join(changed), cfg_added=";".join(added),
                            test_kind=test_kind, test_asserts=n_assert, test_bytes=len(tt), license=lic_name)
    out.append(r2)
with open(sys.argv[5], "w", newline="") as fh:
    w = csv.DictWriter(fh, list(out[0].keys())); w.writeheader(); w.writerows(out)

acc = [r for r in out if r["accessible"]]
print("repos accessible at commit:", len(acc), "/", len(out))
print("licenses:", Counter(r["license"] for r in acc).most_common())
print("tests:", Counter(r["test_kind"] for r in acc).most_common())
cp = Counter(r["cfg_clock_period"] for r in acc if r["cfg_clock_period"] is not None)
print("CLOCK_PERIOD used for hardening (ns):", cp.most_common(15))
print("projects whose config differs from template:", sum(1 for r in acc if r["cfg_changed"] or r["cfg_added"]), "of", sum(1 for r in acc if r["cfg_clock_period"] is not None))
print("most changed template keys:", Counter(k for r in acc for k in r["cfg_changed"].split(";") if k).most_common(12))
print("most added keys:", Counter(k for r in acc for k in r["cfg_added"].split(";") if k).most_common(25))
