#!/usr/bin/env python3
"""Classify each failing design by what it takes to fix it.

Classes, tested in this order (first match wins):
  spec-infeasible  the zero-wire bound misses setup for every SYNTH_STRATEGY. The bound (bound_sta.py) takes
                   the synthesized netlist, keeps wires at zero and clocks ideal, lets the resizer buffer and
                   size it, and ignores async-reset recovery (a buffer-tree problem). LibreLane's own
                   synthesis-only STA is NOT a bound: unbuffered high-fanout reset nets make it pessimistic.
  marginal         a +-1/2-point placement-density perturbation of the default passes
  tool-limited     a fixed recipe from the library passes (same config for every design)
  search-limited   one of the random configs passes (a for-loop with the same budget solves it)
  unresolved       none of the above; the signature of the closest run says what kind of fix is missing

usage: classify.py --default <work dir> [--default ...] --variants <ladder out dir> [...]
                   --bound <ladder out dir> --variants-json <variants.json> [...] --out <prefix>
Writes <prefix>.csv, <prefix>.json (per design detail) and <prefix>.md (summary table).
"""
import argparse, csv, glob, json, os, sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "common"))
from rubric import load_metrics, rubric, signature, worst  # noqa: E402

FAIL_ITEMS = ["unclocked", "setup", "hold", "slew", "cap", "antenna", "route_drc", "magic_drc", "lvs"]


def failing(r, run=None):
    if not r.get("flow_completed"):
        return ["flow"]
    f = []
    # a timing "pass" with registers no clock reaches (e.g. a divided clock base.sdc never defines) is not a pass
    if run and signature(run).get("check_setup", {}).get("unclocked register/latch pins", 0) > 0:
        f.append("unclocked")
    if (r["setup_ws"] or 0) < 0 or (r["setup_vio"] or 0) > 0: f.append("setup")
    if (r["hold_ws"] or 0) < 0 or (r["hold_vio"] or 0) > 0: f.append("hold")
    if r["slew_vio_pins"]: f.append("slew")
    if r["cap_vio_pins"]: f.append("cap")
    if r["antenna_nets"]: f.append("antenna")
    if r["route_drc"]: f.append("route_drc")
    if r["magic_drc"] or r["klayout_drc"]: f.append("magic_drc")
    if r["lvs"]: f.append("lvs")
    return f


def results(d):
    f = os.path.join(d, "results.tsv")
    return {r["design"]: r for r in csv.DictReader(open(f), delimiter="\t")} if os.path.exists(f) else {}


def run_dir(work, name):
    r = os.path.join(work, name, "runs", "ladder")
    return r if os.path.isdir(r) else None


def hint(sig, rub):
    """What the closest failing run says is missing."""
    h = []
    cs = sig.get("check_setup", {})
    if cs.get("unclocked register/latch pins"):
        h.append(f"undefined clock ({cs['unclocked register/latch pins']} unclocked reg pins)")
    paths = sig.get("paths", {})
    setup_kinds = {k.split("_", 1)[1] for k in paths if k.startswith("setup")}
    if setup_kinds:
        if setup_kinds <= {"in-out", "in-reg", "reg-out"}:
            h.append("setup only on I/O paths (" + ",".join(sorted(setup_kinds)) + ")")
        else:
            h.append("reg-reg setup (worst %.2f ns)" % paths.get("setup_reg-reg", {}).get("worst", 0))
    for item in ("slew", "cap"):
        s = sig.get(item, {})
        if s.get("nets"):
            top = sorted(s["by_driver"].items(), key=lambda kv: -kv[1])
            h.append(f"{item}: {s['nets']} nets (+{s['worst_excess_ns']:.3f} ns), driven by "
                     + ", ".join(f"{k} {v}" for k, v in top[:3]))
    if sig.get("slew_nets_with_diodes"):
        h.append(f"{sig['slew_nets_with_diodes']} slew nets carry inserted diodes")
    if rub.get("antenna_nets"): h.append(f"antenna {rub['antenna_nets']} nets")
    if rub.get("route_drc"): h.append(f"route DRC {rub['route_drc']}")
    return "; ".join(h)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--default", action="append", default=[])
    ap.add_argument("--variants", action="append", default=[])
    ap.add_argument("--bound", action="append", default=[])
    ap.add_argument("--variants-json", action="append", default=[])
    ap.add_argument("--bound-json", action="append", default=[], help="bound_sta.py output (JSON lines); overrides --bound")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()

    vmeta = {}
    for f in a.variants_json:
        vmeta.update(json.load(open(f)))
    designs = sorted({v["design"] for v in vmeta.values()})

    def find_default(d):
        for w in a.default:
            r = run_dir(w, d)
            if r: return r
        return None

    per = {}
    for d in designs:
        e = {"design": d, "runs": {}}
        dr = find_default(d)
        if dr:
            rb = rubric(load_metrics(dr))
            e["runs"]["default"] = {"fail": failing(rb, dr), "rubric": rb, "sig": signature(dr)}
        for vd in a.variants:
            res = results(vd)
            for name, row in res.items():
                if not name.startswith(d + "__"): continue
                var = name.split("__")[-1]
                r = run_dir(os.path.join(vd, "work"), name)
                rb = rubric(load_metrics(r)) if r else {"flow_completed": False}
                ent = {"fail": failing(rb, r), "rubric": rb, "exit": row["exit"], "wall_s": float(row["wall_s"])}
                if row["exit"] == "137": ent["fail"] = ["timeout"]
                if rb.get("flow_completed") and ent["fail"]:
                    ent["sig"] = signature(r)
                e["runs"][var] = ent
        bws = {}
        for bd in a.bound:
            for name in results(bd):
                if not name.startswith(d + "__b"): continue
                r = run_dir(os.path.join(bd, "work"), name)
                m = load_metrics(r) if r else None
                if m: bws[name.split("__")[-1]] = worst(m, "timing__setup__ws")
        for bj in a.bound_json:
            for ln in open(bj):
                r = json.loads(ln)
                name = r["run"].split("/work/")[1].split("/")[0]
                if name.startswith(d + "__b") and r.get("ws"):
                    bws[name.split("__")[-1]] = r["ws"].get("timing", r["ws"].get("design"))
        e["bound_ws"] = bws
        per[d] = e

    rows = []
    for d, e in per.items():
        runs = e["runs"]
        passed = lambda pre: sorted(k for k, v in runs.items() if k.startswith(pre) and v["fail"] == [])
        noise, recipes, rand = passed("n"), passed("R"), passed("rand")
        n_noise = sum(1 for k in runs if k.startswith("n")); n_rand = sum(1 for k in runs if k.startswith("rand"))
        n_rec = sum(1 for k in runs if k.startswith("R"))
        bound = max([v for v in e["bound_ws"].values() if v is not None], default=None)
        default_fail = runs.get("default", {}).get("fail")
        if default_fail == []:
            cls = "clean-by-default"
        elif bound is not None and bound < 0:
            cls = "spec-infeasible"
        elif noise:
            cls = "marginal"
        elif recipes:
            cls = "tool-limited"
        elif rand:
            cls = "search-limited"
        else:
            cls = "unresolved"
        # closest run: fewest failing items, then best setup
        cands = [(len(v["fail"]), -(v["rubric"].get("setup_ws") or -99), k) for k, v in runs.items()
                 if v["rubric"].get("flow_completed")]
        best = min(cands)[2] if cands else None
        bsig = runs[best].get("sig", {}) if best else {}
        rows.append({
            "design": d, "class": cls,
            "default_fails": ",".join(default_fail or ["?"]),
            "noise_pass": f"{len(noise)}/{n_noise}", "recipes_pass": ",".join(recipes) or "-",
            "recipes_run": n_rec, "random_pass": f"{len(rand)}/{n_rand}",
            "bound_ws": None if bound is None else round(bound, 2),
            "closest_run": best, "closest_fails": ",".join(runs[best]["fail"]) if best else "",
            "hint": hint(bsig, runs[best]["rubric"]) if best and runs[best]["fail"] else "",
            "default_hint": hint(runs["default"]["sig"], runs["default"]["rubric"]) if "default" in runs and default_fail else "",
        })
    with open(a.out + ".csv", "w", newline="") as fh:
        w = csv.DictWriter(fh, list(rows[0])); w.writeheader(); w.writerows(rows)
    json.dump(per, open(a.out + ".json", "w"), indent=1, default=str)
    with open(a.out + ".md", "w") as fh:
        fh.write("| Design | Class | Default fails | Noise pass | Recipes passing | Random pass | Pre-layout WNS (ns) | Default signature | Closest run still fails on |\n")
        fh.write("|---|---|---|---|---|---|---|---|---|\n")
        for r in sorted(rows, key=lambda r: (r["class"], r["design"])):
            short = r["design"].split("__", 1)[1].replace("tt_um_", "")
            fh.write(f"| {short} | {r['class']} | {r['default_fails']} | {r['noise_pass']} | {r['recipes_pass']} | "
                     f"{r['random_pass']} | {r['bound_ws']} | {r['default_hint']} | "
                     f"{(r['closest_run'] + ': ' + r['hint']) if r['hint'] else '-'} |\n")
    from collections import Counter
    print(Counter(r["class"] for r in rows))
    print("wrote", a.out + ".{csv,json,md}")


if __name__ == "__main__":
    main()
