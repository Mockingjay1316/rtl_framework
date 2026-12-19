#!/usr/bin/env python3
"""Summarize Tiny Tapeout sky130 digital projects from fetched stats/metrics.csv + info.yaml + commit_id.json.
usage: analyze_tt.py <tt_corpus dir> <index dir> <out csv>"""
import csv, glob, json, os, re, sys, statistics as st
from collections import Counter

corpus, idx_dir, out = sys.argv[1:4]
rows = []
for mpath in sorted(glob.glob(os.path.join(corpus, "*", "*", "stats", "metrics.csv"))):
    pdir = os.path.dirname(os.path.dirname(mpath)); shuttle = pdir.split(os.sep)[-2]; macro = os.path.basename(pdir)
    lines = list(csv.reader(open(mpath)))
    ol1 = bool(lines) and lines[0][:2] == ["design", "design_name"]
    if ol1:  # OpenLane 1 wide format: header row + value row
        m = dict(zip(lines[0], lines[1])) if len(lines) > 1 else {}
    else:
        m = dict((r[0], r[1]) for r in lines if len(r) == 2)
    def f(k, d=None):
        try:
            v = float(m[k])
        except (KeyError, ValueError):
            return d
        return d if (v != v or abs(v) > 1e30) else v
    corners = sorted({k.split("corner:")[1] for k in m if "corner:" in k})
    def worst(prefix, fn=min):
        v = [f(f"{prefix}__corner:{c}") for c in corners]; v = [x for x in v if x is not None]
        return fn(v) if v else None
    def tot(prefix):
        v = [f(f"{prefix}__corner:{c}") for c in corners]; v = [x for x in v if x is not None]
        return max(v) if v else None
    info = open(os.path.join(pdir, "info.yaml"), errors="replace").read() if os.path.exists(os.path.join(pdir, "info.yaml")) else ""
    g = lambda key: (re.search(rf'^\s*{key}:\s*"?([^"#\n]*)"?', info, re.M) or [None, ""])[1].strip()
    cid = {}
    if os.path.exists(os.path.join(pdir, "commit_id.json")):
        try: cid = json.load(open(os.path.join(pdir, "commit_id.json")))
        except Exception: pass
    if ol1:
        cells = f("NonPhysCells"); flowfmt = "openlane1"
    else:
        cells = f("design__instance__count__stdcell"); flowfmt = "openlane2+"
    rows.append(dict(
        shuttle=shuttle, macro=macro, language=g("language"), tiles=g("tiles"), clock_hz=g("clock_hz"),
        flow=cid.get("openlane_version", ""), repo=cid.get("repo", ""), commit=cid.get("commit", ""),
        fmt=flowfmt, cells=cells,
        stdcell_area=(None if ol1 else f("design__instance__area__stdcell")), core_area=(f("CoreArea_um^2") if ol1 else f("design__core__area")),
        seq_cells=f("design__instance__count__class:sequential_cell"),
        util=(f("Final_Util", 0) / 100 if ol1 else f("design__instance__utilization")), die_area=f("design__die__area"),
        setup_ws_worst=worst("timing__setup__ws"), hold_ws_worst=worst("timing__hold__ws"),
        setup_ws_tt=f("timing__setup__ws__corner:nom_tt_025C_1v80"),
        setup_vio=tot("timing__setup_vio__count"), hold_vio=tot("timing__hold_vio__count"),
        max_slew_vio=tot("design__max_slew_violation__count"), max_cap_vio=tot("design__max_cap_violation__count"),
        max_fanout_vio=tot("design__max_fanout_violation__count"),
        antenna_nets=f("antenna__violating__nets"), route_drc=f("route__drc_errors"),
        magic_drc=f("magic__drc_error__count"), lvs_err=f("design__lvs_error__count"),
        ir_drop_worst=f("ir__drop__worst"), wirelength=f("route__wirelength"),
        power_w=f("power__total"), lint_warn=f("design__lint_warning__count"),
        n_corners=len(corners),
    ))
keys = list(rows[0].keys())
with open(out, "w", newline="") as fh:
    w = csv.DictWriter(fh, keys); w.writeheader(); w.writerows(rows)

def q(v, ps=(0, .1, .25, .5, .75, .9, .99, 1)):
    v = sorted(x for x in v if x is not None)
    return [round(v[int(p * (len(v) - 1))], 3) for p in ps] if v else []
print("projects with metrics:", len(rows))
print("flow versions:", Counter(r["flow"].split(" ")[0] + " " + ".".join(r["flow"].split(" ")[-1].split(".")[:2]) for r in rows).most_common(8))
print("language:", Counter(r["language"].lower() for r in rows).most_common(12))
print("tiles:", Counter(r["tiles"] for r in rows).most_common())
print("quantiles p0,10,25,50,75,90,99,100")
print(" cells (logic, no fill/tap):", q([r["cells"] for r in rows]))
print(" seq cells:", q([r["seq_cells"] for r in rows]))
print(" util %:", q([r["util"] for r in rows]))
for t in ["1x1", "1x2", "2x2", "3x2", "4x2", "6x2", "8x2", "8x4"]:
    sub = [r for r in rows if r["tiles"] == t]
    if sub: print(f" cells for {t} (n={len(sub)}):", q([r["cells"] for r in sub], (.1, .5, .9, 1)), "util", q([r["util"] for r in sub], (.5, .9)))
allrows = rows
rows = [r for r in allrows if r["fmt"] == "openlane2+" and r["n_corners"] >= 3]
n = len(rows)
print("multi-corner (OpenLane2/LibreLane) rows:", n, "of", len(allrows))
cnt = lambda pred: sum(1 for r in rows if pred(r))
print("signoff status of submitted (taped-out) hardening runs:")
print(" setup ws<0 any corner:", cnt(lambda r: r["setup_ws_worst"] is not None and r["setup_ws_worst"] < 0), "/", n)
print(" hold ws<0 any corner:", cnt(lambda r: r["hold_ws_worst"] is not None and r["hold_ws_worst"] < 0))
print(" max slew vio>0:", cnt(lambda r: (r["max_slew_vio"] or 0) > 0), " max cap vio>0:", cnt(lambda r: (r["max_cap_vio"] or 0) > 0), " fanout>0:", cnt(lambda r: (r["max_fanout_vio"] or 0) > 0))
print(" antenna nets>0:", cnt(lambda r: (r["antenna_nets"] or 0) > 0), " route drc>0:", cnt(lambda r: (r["route_drc"] or 0) > 0), " magic drc>0:", cnt(lambda r: (r["magic_drc"] or 0) > 0), " lvs>0:", cnt(lambda r: (r["lvs_err"] or 0) > 0))
clean = lambda r: all([(r["setup_ws_worst"] or 0) >= 0, (r["hold_ws_worst"] or 0) >= 0, not r["max_slew_vio"], not r["max_cap_vio"], not r["antenna_nets"], not r["route_drc"], not r["magic_drc"], not r["lvs_err"]])
print(" fully clean (timing all corners + slew/cap + antenna + DRC + LVS):", cnt(clean))
print(" no constrained paths (comb./unclocked):", cnt(lambda r: r["setup_ws_worst"] is None))
by = {}
for r in rows:
    by.setdefault(r["shuttle"], []).append(r)
for sh, rs in sorted(by.items()):
    print(f"  {sh}: n={len(rs)} clean={sum(1 for r in rs if clean(r))} setup<0={sum(1 for r in rs if (r['setup_ws_worst'] or 0) < 0)} slew>0={sum(1 for r in rs if (r['max_slew_vio'] or 0) > 0)} antenna>0={sum(1 for r in rs if (r['antenna_nets'] or 0) > 0)} corners={rs[0]['n_corners']}")
print(" setup ws worst (ns):", q([r["setup_ws_worst"] for r in rows]))
print(" hold ws worst (ns):", q([r["hold_ws_worst"] for r in rows]))
print(" ir drop worst (V):", q([r["ir_drop_worst"] for r in rows]))
