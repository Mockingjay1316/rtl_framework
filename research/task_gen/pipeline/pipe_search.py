#!/usr/bin/env python3
"""Search for pipelining tasks: which (design, clock, latency) is infeasible as written but feasible pipelined.

Runs on the host and drives Docker (the EDA image). Steps, each resumable:

  prep   make the variants of every design with make_oracle.py: orig, naive2 (in + out registers),
         ret2 / ret3 (L output stages retimed into the logic), iret3 (fixed input stage + 2 retimed)
  bound  synthesis + zero-wire bound (classify/bound_sta.py) for variants x periods x synthesis strategies
  pick   per design: the clock P where the original's best bound is negative, and a retimed variant's is
         positive (with margin); prefers a P where naive registering also fails ("needs real pipelining")
  equiv  latency check of a variant against the original (adapter/grader/latency.py, the grader's miter): the
         smallest L <= the variant's latency that passes two 20k-cycle random runs (one with resets every
         1000 cycles). A variant that passes at an L below its latency means the outputs do not depend on the
         inputs under random stimulus, so the check is vacuous and the design is dropped. Writes equiv.jsonl.
  flows  real LibreLane flows at the picked P: candidate oracles x recipe ladder, plus naive2 controls
  report one table (markdown) of bounds and flow outcomes

usage: pipe_search.py <step> <work dir> [options]   (see --help of each step)
"""
import argparse, glob, json, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
TASK_GEN = os.path.dirname(HERE)
LADDER = os.path.join(os.path.dirname(TASK_GEN), "task_supply", "run_ladder.sh")
sys.path.insert(0, os.path.join(TASK_GEN, "classify"))
from make_jobs import EXTRA_RECIPES, RECIPES  # noqa: E402

IMG = os.environ.get("EDA_IMAGE", "rtlbench/sky130-eda:3.0.17-r1")
VARIANTS = {"orig": None, "naive2": ("2", "--naive"), "ret2": ("2",), "ret3": ("3",), "iret3": ("3", "--iret")}
LATENCY = {"orig": 0, "naive2": 2, "ret2": 2, "ret3": 3, "iret3": 3}
STRATS = {"bA0": "AREA 0", "bD0": "DELAY 0", "bD4": "DELAY 4"}
UID = f"{os.getuid()}:{os.getgid()}"


def short(d):
    return os.path.basename(d.rstrip("/")).split("__", 1)[-1].replace("tt_um_", "").lower().replace("__", "_")


def docker(args, mounts, cpus=None):
    cmd = ["docker", "run", "--rm", "--network", "none", "--user", UID, "-e", "HOME=/tmp"]
    if cpus:
        cmd += ["--cpuset-cpus", cpus]
    for m in mounts:
        cmd += ["-v", m]
    return subprocess.run(cmd + [IMG] + args, capture_output=True, text=True)


def pstr(p):
    return f"{p:g}"


def set_cfg(src, dst, **kv):
    if os.path.exists(dst):
        shutil.rmtree(dst)
    shutil.copytree(src, dst, ignore=shutil.ignore_patterns("runs", "test", "docs", ".git"))
    c = json.load(open(os.path.join(dst, "config.json")))
    c.update({k: v for k, v in kv.items() if v is not None})
    json.dump(c, open(os.path.join(dst, "config.json"), "w"), indent=1)


def step_prep(a):
    os.makedirs(os.path.join(a.work, "var"), exist_ok=True)
    names = {}
    for d in a.designs:
        d = os.path.abspath(d)
        s = short(d)
        names[s] = d
        for v, args in VARIANTS.items():
            out = os.path.join(a.work, "var", s, v)
            if os.path.exists(os.path.join(out, "config.json")):
                continue
            if args is None:
                set_cfg(d, out)
                continue
            r = docker(["python3", "/tools/make_oracle.py", d, out, *args],
                       [f"{d}:{d}:ro", f"{os.path.abspath(a.work)}:{os.path.abspath(a.work)}", f"{HERE}:/tools:ro"])
            ok = os.path.exists(os.path.join(out, "config.json"))
            print(s, v, "ok" if ok else "FAIL " + (r.stdout + r.stderr)[-400:].replace("\n", " | "))
    old = json.load(open(os.path.join(a.work, "designs.json"))) if os.path.exists(os.path.join(a.work, "designs.json")) else {}
    json.dump({**old, **names}, open(os.path.join(a.work, "designs.json"), "w"), indent=1)


def run_ladder(src, out, slots, jobs, extra=None, prune=True):
    env = {**os.environ, "PRUNE": "1" if prune else "0"}
    if extra:
        env["LL_EXTRA"] = extra
    subprocess.run(["bash", LADDER, IMG, src, out, slots, *jobs], env=env, check=False,
                   stdout=subprocess.DEVNULL)


def step_bound(a):
    work = os.path.abspath(a.work)
    src, out = os.path.join(work, "bsrc"), os.path.join(work, "bound")
    os.makedirs(src, exist_ok=True)
    periods = [float(p) for p in a.periods.split(",")]
    pmap = json.load(open(a.period_map)) if a.period_map else {}  # design -> [periods], overrides --periods
    variants = a.variants.split(",")
    designs = a.only.split(",") if a.only else sorted(pmap or os.listdir(os.path.join(work, "var")))
    done = {json.loads(l)["job"] for l in open(os.path.join(work, "bound.jsonl"))} if os.path.exists(
        os.path.join(work, "bound.jsonl")) else set()
    jobs = []
    for s in designs:
        for v in variants:
            vd = os.path.join(work, "var", s, v)
            if not os.path.exists(os.path.join(vd, "config.json")):
                continue
            for p in pmap.get(s, periods):
                for tag, strat in STRATS.items():
                    if a.strategies and tag not in a.strategies.split(","):
                        continue
                    j = f"{s}__{v}__P{pstr(p)}__{tag}"
                    if j in done:
                        continue
                    set_cfg(vd, os.path.join(src, j), CLOCK_PERIOD=p, SYNTH_STRATEGY=strat)
                    jobs.append(j)
    print(len(jobs), "bound jobs")
    if not jobs:
        return
    run_ladder(src, out, a.slots, jobs, extra="--to OpenROAD.STAPrePNR", prune=False)
    # zero-wire bound for each finished job, several at a time in one container
    runs = [j for j in jobs if os.path.isdir(os.path.join(out, "work", j, "runs", "ladder"))]
    listf = os.path.join(work, "bound_list.txt")
    open(listf, "w").write("\n".join(runs) + "\n")
    n = len(a.slots.split())
    script = ("xargs -a /w/bound_list.txt -P %d -I{} sh -c "
              "'python3 /cls/bound_sta.py /w/bound/work/{}/runs/ladder > /w/bound_out/{}.json 2>/w/bound_out/{}.err'" % n)
    os.makedirs(os.path.join(work, "bound_out"), exist_ok=True)
    docker(["sh", "-c", script], [f"{work}:/w", f"{os.path.join(TASK_GEN, 'classify')}:/cls:ro"])
    with open(os.path.join(work, "bound.jsonl"), "a") as f:
        for j in jobs:
            rec = {"job": j}
            try:
                r = json.loads(open(os.path.join(work, "bound_out", j + ".json")).read().strip().splitlines()[-1])
                rec["ws"] = r.get("ws", {}).get("timing")
                rec["ws_pre"] = r.get("ws", {}).get("pre")
            except Exception as e:
                rec["error"] = str(e)[:200]
            f.write(json.dumps(rec) + "\n")
        # free disk: synthesis-only runs are small, but drop them once bounded
    for j in runs:
        shutil.rmtree(os.path.join(out, "work", j), ignore_errors=True)
    shutil.rmtree(src, ignore_errors=True)


def bounds(work):
    """{design: {variant: {P: best ws over strategies}}}"""
    b = {}
    if not os.path.exists(os.path.join(work, "bound.jsonl")):  # a flows-only work dir (bounds measured elsewhere)
        return b
    for l in open(os.path.join(work, "bound.jsonl")):
        r = json.loads(l)
        if r.get("ws") is None:
            continue
        s, v, p, _ = r["job"].split("__")
        p = float(p[1:])
        cur = b.setdefault(s, {}).setdefault(v, {})
        cur[p] = max(cur.get(p, -1e9), r["ws"])
    return b


def step_pick(a):
    b = bounds(a.work)
    plan = {}
    for s, vs in sorted(b.items()):
        orig = vs.get("orig", {})
        best = None
        for p in sorted(orig, reverse=True):  # loosest clock first
            if orig[p] > -a.infeasible:
                continue
            for v in ("ret2", "iret3", "ret3"):
                if vs.get(v, {}).get(p, -1e9) >= a.margin:
                    naive = vs.get("naive2", {}).get(p)
                    hard = naive is not None and naive < a.naive_margin
                    cand = {"period": p, "oracle_variant": v, "L": LATENCY[v], "orig_bound": orig[p],
                            "oracle_bound": vs[v][p], "naive2_bound": naive, "naive_fails_bound": hard}
                    if best is None or (hard and not best["naive_fails_bound"]):
                        best = cand
                    break
        if best:
            plan[s] = best
        print(s, json.dumps(best) if best else "no P found",
              "|", {v: {pstr(p): round(w, 2) for p, w in sorted(x.items())} for v, x in vs.items()})
    json.dump(plan, open(os.path.join(a.work, "plan.json"), "w"), indent=1)


def recipe(recipes, r, work, s, v):
    """A named recipe, or "n+K" / "n-K": the design's own placement density moved by K points (the
    classification's noise runs; classify/make_jobs.py, same fallback of 60 when the config does not set it)."""
    if r in recipes:
        return recipes[r]
    if r[:1] == "n" and r[1:2] in "+-" and r[2:].isdigit():
        cfg = json.load(open(os.path.join(work, "var", s, v, "config.json")))
        if "PL_TARGET_DENSITY" in cfg:
            # the deprecated OpenLane 1 key (a fraction): LibreLane translates it and lets it override
            # PL_TARGET_DENSITY_PCT, so the noise run must move this one
            d = round(float(cfg["PL_TARGET_DENSITY"]) * 100) + int(r[1:])
            return {"PL_TARGET_DENSITY": d / 100, "PL_TARGET_DENSITY_PCT": d}
        return {"PL_TARGET_DENSITY_PCT": int(cfg.get("PL_TARGET_DENSITY_PCT", 60)) + int(r[1:])}
    if r[:2] == "t+" and r[2:].isdigit():
        # "t+K": K points above the density global placement actually used. When the design's utilization exceeds
        # its configured density, global placement raises the target to fit (GPL-0302) and n-K/n+K change nothing;
        # plan.json's gpl_target_pct (the default flow's GPL-0023 "Placement target density") is that target.
        d = int(json.load(open(os.path.join(work, "plan.json")))[s]["gpl_target_pct"]) + int(r[2:])
        cfg = json.load(open(os.path.join(work, "var", s, v, "config.json")))
        if "PL_TARGET_DENSITY" in cfg:
            return {"PL_TARGET_DENSITY": d / 100, "PL_TARGET_DENSITY_PCT": d}
        return {"PL_TARGET_DENSITY_PCT": d}
    raise SystemExit(f"unknown recipe {r}")


def step_flows(a):
    work = os.path.abspath(a.work)
    plan = json.load(open(os.path.join(work, "plan.json")))
    src, out = os.path.join(work, "fsrc"), os.path.join(work, "flows")
    os.makedirs(src, exist_ok=True)
    done = set()
    if os.path.exists(os.path.join(out, "results.tsv")):
        done = {l.split("\t")[0] for l in open(os.path.join(out, "results.tsv"))}
    jobs = []
    recipes = {"def": {}, **RECIPES, **EXTRA_RECIPES}
    for s, pl in sorted(plan.items()):
        if a.only and s not in a.only.split(","):
            continue
        p = pl["period"]
        cands = [pl["oracle_variant"]] + [v for v in ("ret2", "iret3", "ret3") if v != pl["oracle_variant"]
                                          and v in a.also.split(",")]
        todo = [(v, r) for v in cands for r in a.recipes.split(",") if r]
        todo += [("naive2", r) for r in a.control_recipes.split(",") if r]
        for v, r in todo:
            j = f"{s}__{v}__P{pstr(p)}__{r}"
            if j in done:
                continue
            set_cfg(os.path.join(work, "var", s, v), os.path.join(src, j), CLOCK_PERIOD=p, **recipe(recipes, r, work, s, v))
            jobs.append(j)
    print(len(jobs), "flow jobs")
    if jobs:
        run_ladder(src, out, a.slots, jobs, prune=True)
    collect(work)


EQ_SCRIPT = """import json, sys, tempfile
sys.path.insert(0, "/grader")
import latency
ref, cand, L = sys.argv[1], sys.argv[2], int(sys.argv[3])
rc = json.load(open(ref + "/config.json")); cc = json.load(open(cand + "/config.json"))
runs = [{"cycles": 20000, "seed": 11, "reset_every": 0}, {"cycles": 20000, "seed": 12, "reset_every": 1000}]
with tempfile.TemporaryDirectory() as t:
    r = latency.check_rtl(ref, rc, cand, cc, L, runs, t)
last = r.get("tried", [{}])[-1].get("runs", [])
print(json.dumps({"ok": r["ok"], "L": r.get("L"), "error": r.get("error", "")[:300],
                  "runs": [{k: x.get(k) for k in ("ok", "mismatches", "ref_x_bits", "checked_bits")} for x in last]}))
"""


def step_equiv(a):
    import concurrent.futures as cf
    work = os.path.abspath(a.work)
    plan = json.load(open(os.path.join(work, a.plan)))
    grader = os.path.join(os.path.dirname(TASK_GEN), "..", "adapter", "grader")
    grader = os.path.realpath(grader)
    script = os.path.join(work, "equiv_check.py")
    open(script, "w").write(EQ_SCRIPT)
    jobs = [(s, v) for s in sorted(plan) for v in a.variants.split(",")
            if os.path.exists(os.path.join(work, "var", s, v, "config.json"))]
    slots = a.slots.split()

    def one(i, s, v):
        L = LATENCY[v]
        p = docker(["python3", script, os.path.join(work, "var", s, "orig"), os.path.join(work, "var", s, v), str(L)],
                   [f"{work}:{work}", f"{grader}:/grader:ro"], cpus=slots[i % len(slots)])
        try:
            r = json.loads(p.stdout.strip().splitlines()[-1])
        except Exception:
            r = {"ok": False, "error": (p.stderr or p.stdout)[-300:]}
        r.update({"design": s, "variant": v, "latency": L, "vacuous": bool(r.get("ok") and r.get("L") is not None and r["L"] < L)})
        return r

    with cf.ThreadPoolExecutor(len(slots)) as ex:
        res = list(ex.map(lambda x: one(*x), [(i, s, v) for i, (s, v) in enumerate(jobs)]))
    with open(os.path.join(work, "equiv.jsonl"), "a") as f:
        for r in res:
            f.write(json.dumps(r) + "\n")
            print(r["design"], r["variant"], "ok" if r.get("ok") else "FAIL", "L=%s" % r.get("L"),
                  "VACUOUS" if r["vacuous"] else "", r.get("error", "")[:80])


def summarize(run):
    m = json.load(open(os.path.join(run, "final", "metrics.json")))
    g = lambda k: m.get(k)
    keys = {"setup": "timing__setup__ws", "hold": "timing__hold__ws", "setup_vio": "timing__setup_vio__count",
            "hold_vio": "timing__hold_vio__count", "slew": "design__max_slew_violation__count",
            "cap": "design__max_cap_violation__count", "rdrc": "route__drc_errors", "mdrc": "magic__drc_error__count",
            "lvs": "design__lvs_error__count", "ant": "antenna__violating__nets"}
    r = {k: g(v) for k, v in keys.items()}
    r["pass"] = (all((r[k] or 0) == 0 for k in ("setup_vio", "hold_vio", "slew", "cap", "rdrc", "mdrc", "lvs", "ant"))
                 and r["setup"] is not None and r["setup"] >= 0 and r["hold"] is not None and r["hold"] >= 0)
    return r


def collect(work):
    out = os.path.join(work, "flows")
    res = {}
    for l in list(open(os.path.join(out, "results.tsv")))[1:]:
        j, _, rc, wall = l.rstrip("\n").split("\t")
        rec = {"job": j, "exit": int(rc) if rc.lstrip("-").isdigit() else rc, "wall_s": float(wall)}
        run = os.path.join(out, "work", j, "runs", "ladder")
        try:
            rec.update(summarize(run))
        except Exception as e:
            rec["pass"] = False
            rec["error"] = str(e)[:120]
        res[j] = rec
    with open(os.path.join(work, "flows.jsonl"), "w") as f:
        for r in res.values():
            f.write(json.dumps(r) + "\n")
    return res


def step_report(a):
    work = os.path.abspath(a.work)
    b = bounds(work)
    plan = json.load(open(os.path.join(work, "plan.json"))) if os.path.exists(os.path.join(work, "plan.json")) else {}
    flows = collect(work) if os.path.exists(os.path.join(work, "flows", "results.tsv")) else {}
    print("| design | P (ns) | orig bound | naive2 bound | oracle bound | flows (variant/recipe: setup) |")
    print("|---|---|---|---|---|---|")
    for s, pl in sorted(plan.items()):
        fl = [f for j, f in flows.items() if j.startswith(s + "__")]
        cells = []
        for f in sorted(fl, key=lambda f: f["job"]):
            v, _, r = f["job"][len(s) + 2:].split("__")  # the design name itself contains "__"
            tag = "PASS" if f.get("pass") else ("exit %s" % f["exit"] if f["exit"] else "%.2f" % (f.get("setup") or -99))
            if not f.get("pass") and f["exit"] == 0 and (f.get("slew") or 0):
                tag += f" slew{f['slew']}"
            cells.append(f"{v}/{r}: {tag}")
        bnd = lambda x: "" if x is None else "%+.2f" % x  # closure plans (tighten.py, round2.py) carry no bounds
        print(f"| {s} | {pstr(pl['period'])} | {bnd(pl.get('orig_bound'))} | {bnd(pl.get('naive2_bound'))} | "
              f"{pl.get('oracle_variant', '')} {bnd(pl.get('oracle_bound'))} | {'; '.join(cells)} |")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="step", required=True)
    p = sub.add_parser("prep"); p.add_argument("work"); p.add_argument("designs", nargs="+")
    p = sub.add_parser("bound"); p.add_argument("work"); p.add_argument("--periods", default="10,8,6")
    p.add_argument("--variants", default=",".join(VARIANTS)); p.add_argument("--slots", required=True)
    p.add_argument("--only", default="")
    p.add_argument("--period-map", help="JSON {design: [periods]} (per-design clock grid)")
    p.add_argument("--strategies", default="", help="subset of " + ",".join(STRATS) + " (default: all)")
    p = sub.add_parser("pick"); p.add_argument("work")
    p.add_argument("--infeasible", type=float, default=0.3, help="orig bound must be below -this (ns)")
    p.add_argument("--margin", type=float, default=1.0, help="oracle variant bound must be at least this (ns)")
    p.add_argument("--naive-margin", type=float, default=0.5, help="naive2 counts as failing below this bound (ns)")
    p = sub.add_parser("flows"); p.add_argument("work"); p.add_argument("--slots", required=True)
    p.add_argument("--recipes", default="R1,R4,R5,def"); p.add_argument("--control-recipes", default="R1,R4")
    p.add_argument("--also", default=""); p.add_argument("--only", default="")
    p = sub.add_parser("equiv"); p.add_argument("work"); p.add_argument("--slots", required=True)
    p.add_argument("--variants", default="ret2"); p.add_argument("--plan", default="plan.json")
    p = sub.add_parser("report"); p.add_argument("work")
    a = ap.parse_args()
    {"prep": step_prep, "bound": step_bound, "pick": step_pick, "equiv": step_equiv, "flows": step_flows,
     "report": step_report}[a.step](a)


if __name__ == "__main__":
    main()
