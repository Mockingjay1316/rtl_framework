#!/usr/bin/env python3
"""How many of a design's density perturbations (n-2..n+2) changed its placement.

The classification's noise runs move the placement density of the starting config by a few points. When the
design's utilization exceeds that density, global placement raises the target to fit (OpenROAD GPL-0302, "target
density ... is too low for the available free area") and the run places exactly as the starting config does: the
perturbation tests nothing. This reads each noise run's global-placement log and reports the runs that kept their
own target, the utilization, and the target global placement actually used. A design with fewer than four
effective perturbations gets more (`pipe_search.py` recipes n+3/n+4, or t+1..t+4: K points above that target).

usage: noise_check.py <stage-C work dir> [...] --design <name> [...]
"""
import argparse, glob, json, os, re


def check(dirs, design):
    runs, util, target = {}, None, None
    for w in dirs:
        for j in sorted(glob.glob(os.path.join(w, "flows", "work", f"{design}__orig__*__n[+-][0-9]*"))):
            f = glob.glob(os.path.join(j, "runs", "*", "*-openroad-globalplacement", "openroad-globalplacement.log"))
            if not f:
                continue
            t = open(f[0]).read()
            u = re.search(r"GPL-0019\] Utilization:\s+([0-9.]+)", t)
            g = re.search(r"GPL-0023\] Placement target density:\s+([0-9.]+)", t)
            util = float(u.group(1)) if u else util
            clamped = "GPL-0302" in t
            if clamped and g:
                target = round(float(g.group(1)) * 100)
            runs[j.split("__")[-1]] = not clamped
    return {"design": design, "utilization_pct": util, "clamped_target_pct": target,
            "effective": sorted(k for k, v in runs.items() if v), "clamped": sorted(k for k, v in runs.items() if not v)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dirs", nargs="+")
    ap.add_argument("--design", nargs="+", required=True)
    a = ap.parse_args()
    for d in a.design:
        print(json.dumps(check(a.dirs, d)))


if __name__ == "__main__":
    main()
