#!/usr/bin/env python3
"""Markdown table: TT re-harden (ours) vs shipped status, from collect_runs CSVs + projects_full csv.
usage: tt_reharden_table.py <projects_full.csv> <collect csv> [...]"""
import csv, sys
tt = {f'{r["shuttle"]}__{r["macro"]}': r for r in csv.DictReader(open(sys.argv[1]))}
F = lambda r, k: (float(r[k]) if r and r.get(k) not in (None, "", "None") else None)
def st(r, keys):
    s, h, sl, cap, ant = (F(r, k) for k in keys); bad = []
    if s is not None and s < 0: bad.append(f"setup {s:+.2f}")
    if h is not None and h < 0: bad.append(f"hold {h:+.2f}")
    if sl: bad.append(f"slew {int(sl)}")
    if cap: bad.append(f"cap {int(cap)}")
    if ant: bad.append(f"ant {int(ant)}")
    return ", ".join(bad) or "clean"
rows = []
for f in sys.argv[2:]:
    for r in csv.DictReader(open(f)):
        if r["design"] in tt: rows.append(r)
rows.sort(key=lambda r: float(tt[r["design"]]["cells"]))
print("| TT project | Tile | Cells (shipped) | Clock (ns) | Shipped status | Ours (LibreLane 3.0.17) | Wall (s) | Slot | Largest share |")
print("|---|---|---|---|---|---|---|---|---|")
agree = n = 0
for r in rows:
    t = tt[r["design"]]
    shipped = st(t, ["setup_ws_worst", "hold_ws_worst", "max_slew_vio", "max_cap_vio", "antenna_nets"])
    if r["exit"] == "137": ours = "killed at 30 min"
    elif r["exit"] != "0" or not r.get("cells"): ours = f"flow error ({r['exit']})"
    else:
        ours = st(r, ["setup_ws", "hold_ws", "slew_vio", "cap_vio", "antenna_nets"]); n += 1
        agree += (shipped == "clean") == (ours == "clean")
    ts = {k[2:]: F(r, k) for k in r if k.startswith("t_") and F(r, k)}
    dom = ""
    if ts and r["exit"] == "0":
        k = max(ts, key=ts.get); dom = f"{k.replace('route_detail','detailed route').replace('signoff','DRC/LVS').replace('repair','repair (resizer)')} {100*ts[k]/sum(ts.values()):.0f}%"
    print(f"| {t['macro']} ({t['shuttle']}) | {t['tiles']} | {int(float(t['cells']))} | {t['cfg_clock_period']} | {shipped} | {ours} | {float(r['wall_s']):.0f} | {r['machine']} | {dom or '–'} |")
print(f"\nClean/dirty verdict agrees with the shipped metrics on {agree} of {n} completed runs.")
