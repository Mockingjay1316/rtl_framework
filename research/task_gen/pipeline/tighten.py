#!/usr/bin/env python3
"""Clock-tightening closure candidates: a clock where the starting config cannot pass and a flow change can.

The starting config synthesizes with AREA 0. A zero-wire bound (classify/bound_sta.py, via pipe_search.py
bound) below -0.3 ns for AREA 0 means that config cannot meet the clock even with perfect placement and
routing. A DELAY-synthesis bound well above 0 means a flow change (SYNTH_STRATEGY) leaves room for wires.

A bound is close to P - d, with d the design's critical delay under that strategy. From the original's bounds
at the grid clocks (bound.jsonl of a pipe_search work dir), this script estimates d_area and d_delay (best of
DELAY 0 / DELAY 4) per design. It then places the clock in the window (d_delay + 1.0, d_area - 0.3): at
d_delay + margin, clamped to d_area - 0.3, rounded down to 0.5 ns and kept inside the window. It writes a
period map for `pipe_search.py bound --variants orig`, which confirms the bounds at that clock, and later
(step plan) a plan.json for `pipe_search.py flows`, from the confirmed bounds.

usage: tighten.py window <pipe_search work> --out period_map.json [--margin 1.5] [--exclude a,b]
       tighten.py plan <work with confirmed bounds> --map period_map.json --out plan.json
"""
import argparse, collections, json, math, os


def orig_bounds(work):
    b = collections.defaultdict(dict)
    for l in open(os.path.join(work, "bound.jsonl")):
        r = json.loads(l)
        if r.get("ws") is None:
            continue
        s, v, p, t = r["job"].split("__")
        if v == "orig":
            b[(s, float(p[1:]))][t] = r["ws"]
    return b


def step_window(a):
    """Candidate clocks per design, to be bounded: the 0.5 ns grid strictly between P1, the loosest grid
    clock where DELAY synthesis has less than 1 ns of room, and P2, the tightest grid clock where AREA 0 is
    no longer infeasible (bound >= -0.3; the loosest grid clock + 1.5 if there is none). The window, if any,
    lies in (P1, P2). The resizer recovers more at tight clocks, so the bounds are not linear in P; measuring
    is cheaper than modelling."""
    b = orig_bounds(a.work)
    drop = set(a.exclude.split(",")) if a.exclude else set()
    by = collections.defaultdict(dict)
    for (s, p), d in b.items():
        by[s][p] = d
    pmap, info = {}, {}
    for s, pts in sorted(by.items()):
        if s in drop or not any("bA0" in d for d in pts.values()):
            continue
        dl = {p: max(d.get("bD0", -1e9), d.get("bD4", -1e9)) for p, d in pts.items()}
        p1 = [p for p in pts if dl[p] < 1.0]
        p2 = [p for p, d in pts.items() if "bA0" in d and d["bA0"] >= -0.3]
        if not p1:
            continue
        lo, hi = max(p1), (min(p2) if p2 else max(pts) + 1.5)
        if hi - lo < 0.75:
            continue
        ps = [x / 2 for x in range(math.floor(lo * 2) + 1, math.ceil(hi * 2))]
        ps = [p for p in ps if p not in pts]          # grid clocks already bounded
        if len(ps) > a.max_periods:                    # evenly thinned
            ps = [ps[round(i * (len(ps) - 1) / (a.max_periods - 1))] for i in range(a.max_periods)]
        if ps:
            pmap[s] = ps
            info[s] = {"from": lo, "to": hi}
    json.dump(pmap, open(a.out, "w"), indent=1)
    for s, ps in pmap.items():
        print(s, ps)
    print(len(pmap), "designs,", sum(len(v) for v in pmap.values()), "clocks to bound")


def step_plan(a):
    """Per design, the loosest bounded clock where AREA 0 is infeasible (< -0.3 ns) and DELAY synthesis has
    at least 1 ns of room."""
    b = orig_bounds(a.work)
    by = collections.defaultdict(dict)
    for (s, p), d in b.items():
        by[s][p] = d
    plan = {}
    for s, pts in sorted(by.items()):
        best = None
        for p in sorted(pts):
            d = pts[p]
            if "bA0" not in d:
                continue
            dl = max(d.get("bD0", -1e9), d.get("bD4", -1e9))
            if d["bA0"] < -0.3 and dl >= 1.0:
                best = (p, d, dl)
        if best:
            p, d, dl = best
            rec = "SD0" if d.get("bD0", -1e9) >= d.get("bD4", -1e9) else "SD4"
            plan[s] = {"period": p, "oracle_variant": "orig", "L": 0, "orig_bound": round(dl, 4),
                       "oracle_bound": round(dl, 4), "area0_bound": round(d["bA0"], 4), "delay_recipe": rec,
                       "naive2_bound": None, "naive_fails_bound": None}
            print(s, p, "A0 %+.2f" % d["bA0"], "DELAY %+.2f" % dl, rec)
    json.dump(plan, open(a.out, "w"), indent=1)
    print(len(plan), "in plan")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="step", required=True)
    p = sub.add_parser("window"); p.add_argument("work"); p.add_argument("--out", required=True)
    p.add_argument("--max-periods", type=int, default=4); p.add_argument("--exclude", default="")
    p = sub.add_parser("plan"); p.add_argument("work"); p.add_argument("--out", required=True)
    a = ap.parse_args()
    {"window": step_window, "plan": step_plan}[a.step](a)


if __name__ == "__main__":
    main()
