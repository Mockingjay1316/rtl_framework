#!/usr/bin/env python3
"""How many of a design's density perturbations (n-2..n+2) changed its placement.

The classification's noise runs move the placement density of the starting config by a few points. When the
design's utilization exceeds that density, global placement raises the target to fit (OpenROAD GPL-0302, "target
density ... is too low for the available free area") and the run places exactly as the starting config does: the
perturbation tests nothing. The starting config is raised the same way when its own density is below that level,
so a perturbation that asks for exactly the raised target (no GPL-0302) places like it too. This reads each noise
run's global-placement log (GPL-0023, the target used; GPL-0302, the target asked for), works out the target the
starting config used, max(configured, raised), and reports as effective the runs whose target differs from it, with
the utilization and the raised target. A design with fewer than four effective perturbations gets more
(`pipe_search.py` recipes n+3/n+4, or t+1..t+4: K points above the raised target).

usage: noise_check.py <stage-C work dir> [...] --design <name> [...]
"""
import argparse, glob, json, os, re


def check(dirs, design):
    used, asked, util, target = {}, {}, None, None
    for w in dirs:
        for j in sorted(glob.glob(os.path.join(w, "flows", "work", f"{design}__orig__*__n[+-][0-9]*"))):
            f = glob.glob(os.path.join(j, "runs", "*", "*-openroad-globalplacement", "openroad-globalplacement.log"))
            if not f:
                continue
            t = open(f[0]).read()
            u = re.search(r"GPL-0019\] Utilization:\s+([0-9.]+)", t)
            g = re.search(r"GPL-0023\] Placement target density:\s+([0-9.]+)", t)
            r = re.search(r"GPL-0302\] Target density ([0-9.]+)", t)
            if not g:
                continue
            util = float(u.group(1)) if u else util
            k = j.split("__")[-1]
            used[k] = round(float(g.group(1)) * 100)
            asked[k] = round(float(r.group(1)) * 100) if r else used[k]
            if r:
                target = used[k]
    configured = {asked[k] - int(k[1:]) for k in asked}
    base = None
    if len(configured) == 1:
        base = configured.pop()
        base = max(base, target) if target is not None else base
    eff = sorted(k for k in used if base is None or used[k] != base)
    return {"design": design, "utilization_pct": util, "clamped_target_pct": target, "starting_target_pct": base,
            "effective": eff, "clamped": sorted(k for k in used if k not in eff)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dirs", nargs="+")
    ap.add_argument("--design", nargs="+", required=True)
    a = ap.parse_args()
    for d in a.design:
        print(json.dumps(check(a.dirs, d)))


if __name__ == "__main__":
    main()
