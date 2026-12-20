#!/usr/bin/env python3
"""Classification round 2: from default flows to recipe flows (pipe_search.py work dirs).

Stage A ran `pipe_search.py flows <A> --recipes def` (each design at its TT clock) in one or more work dirs.
`stageb` reads their flows.jsonl and adds every design whose default flow completed (exit 0) but failed
signoff to a stage-B work dir: its var copy and a plan entry. Running it again adds only new designs, and
`pipe_search.py flows <B>` skips finished jobs, so stage B can follow stage A in batches.

Designs whose default flow passes are not closure candidates, and neither are designs without a LICENSE file
(a task redistributes the design's files). A default flow that errors out (lint,
synthesis, placement failure) or ran past the cap is recorded as such and skipped: its starting point is not
"the flow finishes but signoff fails".

`stagec` reads stage B's flows and adds every design where some recipe passes to a stage-C work dir. There the
remaining recipes run, so a task's README can say which recipes pass and which fail (its controls).

usage: round2.py stageb <B work dir> <A work dir> [<A work dir> ...]
       round2.py stagec <C work dir> <B work dir>
       round2.py table <B work dir>[,<C work dir>] <A work dir> [...]     per-design outcome table (markdown)
"""
import json, os, shutil, sys

FAILS = ("setup_vio", "hold_vio", "slew", "cap", "rdrc", "mdrc", "lvs", "ant")


def stage_a(dirs):
    """A work dir whose flows ran here is collected first. A remote one is read from the flows.jsonl copied
    into its local twin (same plan.json and var/)."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
    import pipe_search
    out = {}
    for w in dirs:
        if os.path.exists(os.path.join(w, "flows", "results.tsv")):
            pipe_search.collect(os.path.abspath(w))
        plan = json.load(open(os.path.join(w, "plan.json")))
        p = os.path.join(w, "flows.jsonl")
        if not os.path.exists(p):
            continue
        for l in open(p):
            r = json.loads(l)
            d = r["job"].split("__orig__")[0]
            out[d] = {"work": w, "plan": plan[d], **r}
    return out


def verdict(r):
    if r.get("exit") != 0:
        return "timeout" if r.get("exit") == 124 else "flow-error"
    if r.get("pass"):
        return "pass"
    return "fail:" + ",".join(k for k in FAILS if (r.get(k) or 0) > 0) if any((r.get(k) or 0) > 0 for k in FAILS) \
        else "fail:setup/hold"


def step_stageb(b, dirs):
    a = stage_a(dirs)
    os.makedirs(os.path.join(b, "var"), exist_ok=True)
    pf = os.path.join(b, "plan.json")
    plan = json.load(open(pf)) if os.path.exists(pf) else {}
    new = unlic = 0
    for d, r in sorted(a.items()):
        if d in plan or not verdict(r).startswith("fail"):
            continue
        if not os.path.exists(os.path.join(r["work"], "var", d, "orig", "LICENSE")):
            unlic += 1  # a task would redistribute the design: no LICENSE file, no task
            continue
        dst = os.path.join(b, "var", d, "orig")
        if not os.path.isdir(dst):
            shutil.copytree(os.path.join(r["work"], "var", d, "orig"), dst)
        plan[d] = {**r["plan"], "default": verdict(r), "default_setup": r.get("setup")}
        new += 1
    json.dump(plan, open(pf, "w"), indent=1)
    print(f"{len(a)} default flows read, {new} designs added, {len(plan)} in stage B ({unlic} failing designs skipped: no LICENSE)")


def recipe_flows(work):
    """{design: {recipe: flow record}} of a recipe-stage work dir (collected first if its flows ran here)."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
    import pipe_search
    if os.path.exists(os.path.join(work, "flows", "results.tsv")):
        pipe_search.collect(os.path.abspath(work))
    bf = {}
    p = os.path.join(work, "flows.jsonl")
    if os.path.exists(p):
        for l in open(p):
            r = json.loads(l)
            d, rec = r["job"].split("__orig__")[0], r["job"].split("__")[-1]
            bf.setdefault(d, {})[rec] = r
    return bf


def step_stagec(c, dirs):
    b = dirs[0]
    bf = recipe_flows(b)
    bplan = json.load(open(os.path.join(b, "plan.json")))
    os.makedirs(os.path.join(c, "var"), exist_ok=True)
    pf = os.path.join(c, "plan.json")
    plan = json.load(open(pf)) if os.path.exists(pf) else {}
    new = 0
    for d, rec in sorted(bf.items()):
        ok = sorted(k for k, x in rec.items() if x.get("pass"))
        if d in plan or not ok:
            continue
        dst = os.path.join(c, "var", d, "orig")
        if not os.path.isdir(dst):
            shutil.copytree(os.path.join(b, "var", d, "orig"), dst)
        plan[d] = {**bplan[d], "stage_b_pass": ok}
        new += 1
    json.dump(plan, open(pf, "w"), indent=1)
    print(f"{len(bf)} stage-B designs read, {new} with a passing recipe added, {len(plan)} in stage C")


def step_table(b, dirs):
    a = stage_a(dirs)
    bf = {}
    for w in b.split(","):
        for d, rec in recipe_flows(w).items():
            bf.setdefault(d, {}).update(rec)
    print("| design | TT flags | default | recipes that pass | recipes that fail |")
    print("|---|---|---|---|---|")
    for d, r in sorted(a.items()):
        rec = bf.get(d, {})
        ok = [k for k, x in sorted(rec.items()) if x.get("pass")]
        bad = [f"{k} ({verdict(x)[5:] or verdict(x)})" for k, x in sorted(rec.items()) if not x.get("pass")]
        print(f"| {d} | {','.join(r['plan'].get('tt_flags', []))} | {verdict(r)} | {', '.join(ok)} | {'; '.join(bad)} |")


def main():
    step, b, dirs = sys.argv[1], sys.argv[2], sys.argv[3:]
    {"stageb": step_stageb, "stagec": step_stagec, "table": step_table}[step](b, dirs)


if __name__ == "__main__":
    main()
