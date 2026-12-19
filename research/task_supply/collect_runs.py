#!/usr/bin/env python3
"""Collect results of run_ladder.sh outputs into one CSV: size, QoR, signoff status, runtime breakdown, peak memory.
usage: collect_runs.py <out csv> <label>=<ladder out dir> [...]"""
import csv, glob, json, os, re, sys

def hms(s):
    h, m, sec = s.split(":"); return int(h) * 3600 + int(m) * 60 + float(sec)
def mib(s):
    n, u = re.match(r"([\d.]+)\s*(\w+)", s).groups(); n = float(n)
    return n * {"B": 1 / 2**20, "KiB": 1 / 1024, "MiB": 1, "GiB": 1024}.get(u, 1)
CATS = [("synth", r"yosys"), ("route_detail", r"detailedrouting"), ("route_global", r"globalrouting|antenna|repairantenna"),
        ("repair", r"repair|resizer"), ("cts", r"cts"),
        ("place", r"placement|floorplan|ioplacement|tapendcap|generatepdn|cutrows|macro|globalplacement|basicmacro"),
        ("sta", r"sta|rcx|irdrop|checkmacro"), ("signoff", r"magic|klayout|netgen|lvs|drc|xor|streamout|spice"),]
out_rows = []
for arg in sys.argv[2:]:
    label, d = arg.split("=", 1)
    res = {r["design"]: r for r in csv.DictReader(open(os.path.join(d, "results.tsv")), delimiter="\t")}
    for design, r in res.items():
        runs = glob.glob(os.path.join(d, "work", design, "runs", "ladder"))
        row = dict(machine=label, design=design, exit=r["exit"], wall_s=float(r["wall_s"]))
        if runs:
            run = runs[0]; cat_t = {c: 0.0 for c, _ in CATS}; cat_t["other"] = 0.0; peak = 0.0
            for ps in glob.glob(os.path.join(run, "*", "*.process_stats.json")):
                step = os.path.basename(os.path.dirname(ps)).split("-", 1)[1]
                j = json.load(open(ps)); t = hms(j["time"]["runtime"]); peak = max(peak, mib(j["peak_resources"]["memory_rss"]))
                for c, pat in CATS:
                    if re.search(pat, step): cat_t[c] += t; break
                else: cat_t["other"] += t
            row.update({f"t_{c}": round(v, 1) for c, v in cat_t.items()}); row["peak_rss_mib"] = round(peak)
            mf = os.path.join(run, "final", "metrics.json")
            if os.path.exists(mf):
                m = json.load(open(mf))
                def corner_vals(prefix):
                    return [v for k, v in m.items() if k.startswith(prefix + "__corner:") and isinstance(v, (int, float))]
                def worst(prefix, fn=min):
                    v = [x for x in corner_vals(prefix) if abs(x) < 1e30]; return fn(v) if v else None
                row.update(
                    cells=m.get("design__instance__count__stdcell"), stdcell_area=m.get("design__instance__area__stdcell"),
                    die_area=m.get("design__die__area"), util=m.get("design__instance__utilization"),
                    setup_ws=worst("timing__setup__ws"), hold_ws=worst("timing__hold__ws"),
                    setup_vio=worst("timing__setup_vio__count", max), hold_vio=worst("timing__hold_vio__count", max),
                    slew_vio=worst("design__max_slew_violation__count", max), cap_vio=worst("design__max_cap_violation__count", max),
                    fanout_vio=worst("design__max_fanout_violation__count", max),
                    antenna_nets=m.get("antenna__violating__nets"), route_drc=m.get("route__drc_errors"),
                    magic_drc=m.get("magic__drc_error__count"), klayout_drc=m.get("klayout__drc_error__count"),
                    lvs=m.get("design__lvs_error__count"), ir_drop=m.get("ir__drop__worst"), power_w=m.get("power__total"),
                )
        out_rows.append(row)
keys = []
for r in out_rows:
    for k in r:
        if k not in keys: keys.append(k)
with open(sys.argv[1], "w", newline="") as fh:
    w = csv.DictWriter(fh, keys); w.writeheader(); w.writerows(out_rows)
print(len(out_rows), "rows ->", sys.argv[1])
