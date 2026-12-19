#!/usr/bin/env python3
"""Markdown runtime table from collect_runs.py CSVs.
usage: ladder_table.py <arm64 csv> <amd64 csv> [<tt little csv>]"""
import csv, sys, statistics as st
F = lambda r, k: (float(r[k]) if r and r.get(k) not in (None, "", "None") else None)
arm = {r["design"]: r for r in csv.DictReader(open(sys.argv[1]))}
amd = {r["design"]: r for r in csv.DictReader(open(sys.argv[2]))}
def status(r):
    if r["exit"] == "137": return "killed at 30 min"
    if r["exit"] != "0": return f"flow error ({r['exit']})"
    bad = []
    if (F(r, "setup_ws") or 0) < 0: bad.append("setup")
    if (F(r, "hold_ws") or 0) < 0: bad.append("hold")
    if F(r, "slew_vio"): bad.append("slew")
    if F(r, "cap_vio"): bad.append("cap")
    if F(r, "antenna_nets"): bad.append("antenna")
    if F(r, "magic_drc") or F(r, "lvs"): bad.append("DRC/LVS")
    return "clean" if not bad else "dirty: " + ",".join(bad)
def dom(r):
    if r["exit"] != "0": return "–"
    ts = {k[2:]: F(r, k) for k in r if k.startswith("t_") and F(r, k)}
    if not ts: return ""
    tot = sum(ts.values()); k = max(ts, key=ts.get)
    return f"{k.replace('route_detail','detailed route').replace('signoff','DRC/LVS').replace('repair','repair (resizer)')} {100*ts[k]/tot:.0f}%"
rows = [r for r in arm.values() if F(r, "cells") or r["exit"] == "137"]
rows.sort(key=lambda r: F(r, "cells") or 1e9)
print("| Design | Cells | Die (mm²) | Util | arm64 4C (s) | amd64 4vCPU (s) | Largest share | Default-config status |")
print("|---|---|---|---|---|---|---|---|")
ratios = []
for r in rows:
    a = amd.get(r["design"])
    at = F(a, "wall_s") if a and a["exit"] == "0" else None
    if at and r["exit"] == "0": ratios.append(at / F(r, "wall_s"))
    die = F(r, "die_area"); util = F(r, "util")
    print(f"| {r['design']} | {int(F(r,'cells')) if F(r,'cells') else '–'} | {die/1e6:.3f} | {util:.2f} | {F(r,'wall_s'):.0f} | {('%.0f' % at) if at else ('≥1800 (killed)' if a and a['exit']=='137' else '–')} | {dom(r)} | {status(r)} |"
          if die is not None else f"| {r['design']} | – | – | – | {F(r,'wall_s'):.0f} | – | – | {status(r)} |")
if ratios:
    print(f"\namd64/arm64 wall-time ratio over {len(ratios)} designs: median {st.median(ratios):.2f}, range {min(ratios):.2f}–{max(ratios):.2f}")
peaks = [F(r, "peak_rss_mib") for r in arm.values() if F(r, "peak_rss_mib")]
if peaks: print(f"peak step RSS: max {max(peaks):.0f} MiB")
