#!/usr/bin/env python3
"""Compare our LibreLane 3.0.17 re-harden of TT projects vs. the metrics they shipped with.
usage: compare_tt.py <collect_runs csv> <tt projects_full csv>"""
import csv, sys
ours = {r["design"]: r for r in csv.DictReader(open(sys.argv[1]))}
tt = {f'{r["shuttle"]}__{r["macro"]}': r for r in csv.DictReader(open(sys.argv[2]))}
F = lambda r, k: (float(r[k]) if r.get(k) not in (None, "", "None") else None)
def status(r, keys):
    s, h, sl, cap, ant = (F(r, k) for k in keys)
    bad = []
    if s is not None and s < 0: bad.append(f"setup{s:+.2f}")
    if h is not None and h < 0: bad.append(f"hold{h:+.2f}")
    if sl: bad.append(f"slew{int(sl)}")
    if cap: bad.append(f"cap{int(cap)}")
    if ant: bad.append(f"ant{int(ant)}")
    return ",".join(bad) or "CLEAN"
print(f'{"design":58s} {"cells(ship/ours)":>17s} {"wall_s":>7s}  shipped -> ours')
agree = n = 0
for d, r in ours.items():
    if d not in tt: continue
    t = tt[d]
    if r["exit"] != "0" or not r.get("cells"):
        print(f"{d:58s} {'':17s} {r['wall_s']:>7s}  FLOW_FAIL exit={r['exit']}"); continue
    a = status(t, ["setup_ws_worst", "hold_ws_worst", "max_slew_vio", "max_cap_vio", "antenna_nets"])
    b = status(r, ["setup_ws", "hold_ws", "slew_vio", "cap_vio", "antenna_nets"])
    n += 1; agree += (a == "CLEAN") == (b == "CLEAN")
    print(f"{d:58s} {int(float(t['cells'])):>8d}/{int(float(r['cells'])):<8d} {float(r['wall_s']):7.1f}  {a} -> {b}")
print(f"clean/dirty status agrees on {agree}/{n}")
