#!/usr/bin/env python3
"""Composite instances with no valid oracle whose oracle + R4 fails the reference only by a small hold violation
(> -0.3 ns, setup >= 0, no slew/cap) or by a few slew violations (1-10, setup >= 0.5, hold >= 0), and both naive
starts fail the reference. These get one more oracle flow with R7 (R4 with post-route resizer timing back on).
Over six chunks R7 rescued 6 of 6 hold-only cases and 0 of 10 slew-limited ones, so by default only the hold-only
ones are listed; --with-slew lists both kinds.
usage: r7_cands.py [--with-slew] <pilot dir> [...]   prints '<pilot dir> <instance> [...]' per pilot dir"""
import json, os, sys
with_slew = "--with-slew" in sys.argv
for c in [x for x in sys.argv[1:] if x != "--with-slew"]:
    recs = {}
    p = os.path.join(c, "stage2.jsonl")
    if not os.path.exists(p):
        continue
    for l in open(p):
        r = json.loads(l); recs[(r["name"], r["variant"])] = r
    ok = lambda r: bool(r and r.get("own", {}).get("pass") and r.get("ref", {}).get("pass") and r.get("gl_ok"))
    cands = []
    for n in sorted({n for n, _ in recs}):
        v = {var: r for (nn, var), r in recs.items() if nn == n}
        if any(ok(v.get(x)) for x in ("oracle", "oracle_R4", "oracle_R5", "oracle_R7")) or "oracle_R7" in v:
            continue
        if v.get("base_R4", {}).get("ref", {}).get("pass") or v.get("base", {}).get("ref", {}).get("pass"):
            continue
        ref = v.get("oracle_R4", {}).get("ref", {})
        if not ref or ref.get("ws_setup") is None:
            continue
        sl, cp = ref.get("slew_vio") or 0, ref.get("cap_vio") or 0
        hold_only = ref["ws_setup"] >= 0 and sl == 0 and cp == 0 and -0.3 < ref["ws_hold"] < 0
        few_slew = ref["ws_setup"] >= 0.5 and 0 < sl <= 10 and ref["ws_hold"] >= 0
        if hold_only or (with_slew and few_slew):
            cands.append(n)
    if cands:
        print(c, *cands)
