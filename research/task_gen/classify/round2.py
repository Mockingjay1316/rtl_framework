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

A stage-B dir may have an overflow twin `<B>2`: designs moved there run on extra slots, `stageb` does not add
them again and `stagec`/`table` read both. `stagec` reads stage B's flows and adds every design where some recipe passes to a stage-C work dir. There the
remaining recipes run, so a task's README can say which recipes pass and which fail (its controls).

usage: round2.py stageb <B work dir> <A work dir> [<A work dir> ...]   (<B>/skip.txt, optional: designs to leave out)
       round2.py stagec <C work dir> <B work dir>
       round2.py table <B work dir>[,<C work dir>] <A work dir> [...]     per-design outcome table (markdown)
       round2.py diag <flow work dir> [...]   rubric and failure signature of finished flows (for a task's fail note)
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


def b_dirs(b):
    """A stage-B (or stage-C) work dir and its overflow twins <B>2, <B>3, ... (designs moved there to run on extra
    slots)."""
    out, i = [b], 2
    while os.path.isdir(f"{b}{i}"):
        out.append(f"{b}{i}"); i += 1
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
    elsewhere = set()
    for o in b_dirs(b)[1:]:
        elsewhere |= set(json.load(open(os.path.join(o, "plan.json"))))
    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, os.path.join(here, "..", "common"))
    from rubric import signature
    # <B>/skip.txt (optional): designs not to stage, one per line, e.g. the same repo already prepared on another
    # shuttle (a task would duplicate one that exists)
    sf = os.path.join(b, "skip.txt")
    skip = set(open(sf).read().split()) if os.path.exists(sf) else set()
    new = unlic = unclk = skipped = 0
    for d, r in sorted(a.items()):
        if d in plan or d in elsewhere or not verdict(r).startswith("fail"):
            continue
        if d in skip:
            skipped += 1
            continue
        if not os.path.exists(os.path.join(r["work"], "var", d, "orig", "LICENSE")):
            unlic += 1  # a task would redistribute the design: no LICENSE file, no task
            continue
        # unclocked registers: a constraints problem, not a flow-settings one (see stagec). Checked where the
        # default run is local; a remote A dir's designs are checked at stage C on their stage-B runs.
        run = os.path.join(r["work"], "flows", "work", r["job"], "runs", "ladder")
        if os.path.isdir(run) and signature(run).get("check_setup", {}).get("unclocked register/latch pins", 0):
            unclk += 1
            continue
        dst = os.path.join(b, "var", d, "orig")
        if not os.path.isdir(dst):
            shutil.copytree(os.path.join(r["work"], "var", d, "orig"), dst)
        plan[d] = {**r["plan"], "default": verdict(r), "default_setup": r.get("setup")}
        new += 1
    json.dump(plan, open(pf, "w"), indent=1)
    print(f"{len(a)} default flows read, {new} designs added, {len(plan)} in stage B ({unlic} failing designs skipped: "
          f"no LICENSE; {unclk}: unclocked registers" + (f"; {skipped}: in skip.txt" if skip else "") + ")")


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
    bf, bplan, home = {}, {}, {}
    for b in b_dirs(dirs[0]):
        for d, rec in recipe_flows(b).items():
            bf[d] = rec
            home[d] = b
        bplan.update(json.load(open(os.path.join(b, "plan.json"))))
    os.makedirs(os.path.join(c, "var"), exist_ok=True)
    pf = os.path.join(c, "plan.json")
    plan = json.load(open(pf)) if os.path.exists(pf) else {}
    elsewhere = set()  # designs moved to a stage-C overflow twin <C>2, <C>3, ... (see b_dirs)
    for o in b_dirs(c)[1:]:
        elsewhere |= set(json.load(open(os.path.join(o, "plan.json"))))
    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, os.path.join(here, "..", "common"))
    from rubric import signature
    sf = os.path.join(dirs[0], "skip.txt")  # the stage-B skip list (see step_stageb) applies here too
    skip = set(open(sf).read().split()) if os.path.exists(sf) else set()
    new = unclk = 0
    for d, rec in sorted(bf.items()):
        ok = sorted(k for k, x in rec.items() if x.get("pass"))
        if d in plan or d in elsewhere or not ok or d in skip:
            continue
        # registers no clock reaches make a timing "pass" vacuous there, and the closure grader fails
        # clocks_covered: that is a constraints task, not a flow-settings one (the method's second correction)
        b = home[d]
        run = os.path.join(b, "flows", "work", rec[ok[0]]["job"], "runs", "ladder")
        n = signature(run).get("check_setup", {}).get("unclocked register/latch pins", 0)
        if n:
            unclk += 1
            print(f"  {d}: {ok[0]} passes but {n} register pins are unclocked; skipped")
            continue
        dst = os.path.join(c, "var", d, "orig")
        if not os.path.isdir(dst):
            shutil.copytree(os.path.join(b, "var", d, "orig"), dst)
        plan[d] = {**bplan[d], "stage_b_pass": ok}
        new += 1
    json.dump(plan, open(pf, "w"), indent=1)
    print(f"{len(bf)} stage-B designs read, {new} with a passing recipe added, {len(plan)} in stage C ({unclk} skipped: unclocked registers)")


def step_table(b, dirs):
    a = stage_a(dirs)
    bf = {}
    for w in [x for y in b.split(",") for x in b_dirs(y)]:
        for d, rec in recipe_flows(w).items():
            bf.setdefault(d, {}).update(rec)
    print("| design | TT flags | default | recipes that pass | recipes that fail |")
    print("|---|---|---|---|---|")
    for d, r in sorted(a.items()):
        rec = bf.get(d, {})
        ok = [k for k, x in sorted(rec.items()) if x.get("pass")]
        bad = [f"{k} ({verdict(x)[5:] or verdict(x)})" for k, x in sorted(rec.items()) if not x.get("pass")]
        print(f"| {d} | {','.join(r['plan'].get('tt_flags', []))} | {verdict(r)} | {', '.join(ok)} | {'; '.join(bad)} |")


def step_diag(first, rest):
    """Per flow: the signoff rubric and classify.py's hint (slew/cap nets with driver classes, diode-loaded nets)."""
    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, os.path.join(here, "..", "common"))
    sys.path.insert(0, here)
    from rubric import load_metrics, rubric, signature
    from classify import hint
    for w in [first] + rest:
        run = os.path.join(w, "runs", "ladder")
        rub = rubric(load_metrics(run))
        sig = signature(run)
        keep = {k: v for k, v in rub.items() if v not in (None, 0, False)}
        print(os.path.basename(w.rstrip("/")), json.dumps(keep))
        print("  ", hint(sig, rub))


def main():
    step, b, dirs = sys.argv[1], sys.argv[2], sys.argv[3:]
    if step == "diag":
        return step_diag(b, dirs)
    {"stageb": step_stageb, "stagec": step_stagec, "table": step_table}[step](b, dirs)


if __name__ == "__main__":
    main()
