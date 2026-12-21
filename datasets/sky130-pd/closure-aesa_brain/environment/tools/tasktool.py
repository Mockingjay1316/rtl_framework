#!/usr/bin/env python3
"""Agent-side helpers for an rtlbench task (/opt/task/bin/{flow,check,gltest,equiv} call this file).

They call the same code the grader uses (/opt/task/lib), with the task's public settings (/opt/task/task.json).
"""
import argparse, json, os, sys, tempfile

TASK = "/opt/task"
sys.path.insert(0, os.path.join(TASK, "lib"))
import latency, metrics, ref_sta, rules, runner  # noqa: E402

WORK = os.environ.get("TASK_WORK", "/work")
SPEC = json.load(open(os.path.join(TASK, "task.json")))


def cmd_flow(a):
    print(f"[flow] librelane on {WORK}/config.json, run tag '{a.tag}', {SPEC['cores']} cores", flush=True)
    log = os.path.join(WORK, "runs", f"{a.tag}.log")
    os.makedirs(os.path.dirname(log), exist_ok=True)
    r = runner.run_flow(WORK, a.tag, SPEC["cores"], log=log)
    print(f"[flow] exit {r['rc']} after {r['wall_s']} s; full log: {log}")
    if r["rc"]:
        os.system(f"tail -n 25 {log}")
    cmd_check(a)


def cmd_check(a):
    ok = True
    try:
        cfg = json.load(open(os.path.join(WORK, "config.json")))
    except (OSError, ValueError) as e:
        print(f"config.json: cannot parse ({e})"); return 1
    errs = rules.check_config(cfg, SPEC["config_rules"], WORK)
    for f in rules.referenced_sdc_files(cfg, SPEC["config_rules"]):
        p = os.path.join(WORK, f)
        errs += rules.check_sdc(p) if os.path.isfile(p) else [f"{f}: referenced by config.json but missing"]
    print("rules: " + ("OK" if not errs else "VIOLATED (the grader would score 0)"))
    for e in errs:
        print("  - " + e)
    run = os.path.join(WORK, "runs", a.tag)
    m = metrics.load_metrics(run)
    if m is None:
        print(f"run '{a.tag}': no final/metrics.json (flow not run or did not finish)")
        return 1
    phys = metrics.physical(m)
    print(f"run '{a.tag}' (flow's own reports):")
    for k, v in phys.items():
        print(f"  {k:24s} {v}")
    w = metrics.check_setup_warnings(run)
    print("  check_setup warnings    " + (json.dumps(w) if w else "none"))
    ref = SPEC.get("public_ref_sdc")
    if ref:
        s = ref_sta.analyze(run, ref)["all"]
        print(f"reference STA ({ref}, 9 corners), as the grader computes it:")
        for k in ("ws_setup", "ws_hold", "setup_vio", "hold_vio", "slew_vio", "cap_vio", "unclocked", "unconstrained"):
            print(f"  {k:24s} {s[k]}")
    else:
        print("reference STA: the grader re-times the layout with its own constraints derived from the specification")
    return 0 if ok else 1


def cmd_gltest(a):
    run = os.path.join(WORK, "runs", a.tag)
    cfg = json.load(open(os.path.join(WORK, "config.json")))
    gl = SPEC["gl"]
    if gl["kind"] == "latency":
        nl = runner.find_run_file(run, "nl", cfg["DESIGN_NAME"])
        if not nl:
            print(f"run '{a.tag}' has no final netlist"); return 1
        L = a.latency if a.latency is not None else gl.get("L", 0)
        ref = os.path.join(TASK, "original") if os.path.isdir(os.path.join(TASK, "original")) else WORK
        wd = tempfile.mkdtemp(prefix="gltest_")
        g = latency.check_gl(ref, json.load(open(os.path.join(ref, "config.json"))), nl, cfg["DESIGN_NAME"], L,
                             gl["public_run"], wd)
        print(json.dumps(g, indent=1))
        print(f"gate-level check (latency {L}): " + ("PASS" if g.get("ok") else "FAIL"))
        return 0 if g.get("ok") else 1
    pnl = runner.find_run_file(run, "pnl", cfg["DESIGN_NAME"])
    if not pnl:
        print(f"run '{a.tag}' has no final powered netlist"); return 1
    wd = os.path.join(tempfile.gettempdir(), f"gltest_{a.tag}")
    res, ok = runner.gl_cocotb(WORK, gl["tests"], pnl, wd)
    for t, r in res.items():
        print(f"  {t}: {r}  (log: {wd}/{t}/make_gl.log)")
    print("gate-level tests: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


def cmd_equiv(a):
    fn = SPEC["functional"]
    wd = tempfile.mkdtemp(prefix="equiv_")
    ref = os.path.join(TASK, "original")
    rc, cc = json.load(open(os.path.join(ref, "config.json"))), json.load(open(os.path.join(WORK, "config.json")))
    res = latency.check_rtl(ref, rc, WORK, cc, fn["max_latency"], fn["public_runs"], wd)
    print(json.dumps({k: v for k, v in res.items() if k != "tried"}, indent=1))
    for t in res.get("tried", []):
        print(f"  L={t['L']}: " + ", ".join(f"{r.get('mismatches')} mismatches" + (f" ({r['error']})" if r.get('error') else "")
                                          for r in t["runs"]))
    if a.netlist and res.get("ok"):
        nl = runner.find_run_file(os.path.join(WORK, "runs", a.netlist), "nl", cc["DESIGN_NAME"])
        g = latency.check_gl(ref, rc, nl, cc["DESIGN_NAME"], res["L"], SPEC["gl"]["public_run"], wd)
        print("gate-level (run '%s'): %s" % (a.netlist, json.dumps(g)))
    return 0 if res.get("ok") else 1


def main():
    prog = sys.argv.pop(1) if len(sys.argv) > 1 else ""
    if prog not in ("flow", "check", "gltest", "equiv"):
        print("usage: tasktool.py flow|check|gltest|equiv ..."); return 2
    ap = argparse.ArgumentParser(prog=prog)
    if prog == "equiv":
        ap.add_argument("--netlist", metavar="TAG", help="also check the final gate-level netlist of runs/TAG")
        return cmd_equiv(ap.parse_args())
    ap.add_argument("tag", nargs="?", default="latest", help="run tag under /work/runs (default: latest)")
    if prog == "gltest" and SPEC["gl"]["kind"] == "latency" and SPEC.get("functional", {}).get("kind") == "latency":
        ap.add_argument("--latency", type=int, help="pipeline latency to check (default: the one `equiv` finds)")
    a = ap.parse_args()
    if prog == "gltest" and getattr(a, "latency", None) is None and SPEC.get("functional", {}).get("kind") == "latency":
        fn = SPEC["functional"]
        ref = os.path.join(TASK, "original")
        r = latency.check_rtl(ref, json.load(open(os.path.join(ref, "config.json"))), WORK,
                              json.load(open(os.path.join(WORK, "config.json"))), fn["max_latency"],
                              fn["public_runs"][:1], tempfile.mkdtemp(prefix="equiv_"))
        a.latency = r.get("L")
        if a.latency is None:
            print("RTL is not latency-equivalent for any allowed latency (run `equiv`)"); return 1
    if not hasattr(a, "latency"):
        a.latency = None
    return {"flow": cmd_flow, "check": cmd_check, "gltest": cmd_gltest}[prog](a)


if __name__ == "__main__":
    sys.exit(main())
