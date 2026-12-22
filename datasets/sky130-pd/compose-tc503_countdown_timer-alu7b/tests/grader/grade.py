#!/usr/bin/env python3
"""rtlbench verifier: grade one submission of a SKY130 physical-design task.

usage (in the verifier container, as root): grade.py /tests/spec.json [--work /work] [--out /logs/verifier]

Steps (every number comes from a tool run here, never from files the agent produced):
  1. Rebuild the design from the pristine copy in /tests/hidden/design, overlaying only the task's editable
     files from the submitted /work.
  2. Check the submitted config.json against the task's rules and every referenced SDC file against the SDC
     command allowlist (rules.py).
  3. Pipelining tasks: latency-equivalence of the submitted RTL against the original (hidden seeds).
  4. Run the full LibreLane flow on the rebuilt design as the unprivileged `flow` user, with the task's core
     count and a wall-clock cap.
  5. Read the flow's physical checks (routing DRC, Magic DRC, LVS, antenna) from final/metrics.json; re-time
     the final netlist + SPEF against the task's reference SDC at all 9 corners (ref_sta.py); run the
     gate-level check (cocotb tests or the latency miter) on the final netlist.
  6. reward = 1 iff every rubric item passes. Writes reward.json (flat numbers), report.json and report.md.
"""
import argparse, json, math, os, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import latency, metrics, ref_sta, rules, runner  # noqa: E402

FLOW_USER = "flow"
ITEM_DOC = {
    "config_ok": "submitted config.json follows the task rules; SDC files use only allowed commands",
    "functional": "submitted RTL is latency-L equivalent to the original for some L <= max latency (RTL sim)",
    "flow_ok": "LibreLane flow finished within the cap and wrote final GDS, netlists, SPEF and metrics",
    "route_drc": "route__drc_errors == 0 (OpenROAD detailed routing)",
    "magic_drc": "magic__drc_error__count == 0 (Magic DRC on the final layout)",
    "lvs": "design__lvs_error__count == 0 (Netgen LVS)",
    "antenna": "antenna__violating__nets == 0 (OpenROAD antenna check after routing)",
    "setup": "reference STA, 9 corners: worst setup slack >= 0 and no setup violations",
    "hold": "reference STA, 9 corners: worst hold slack >= 0 and no hold violations",
    "slew_cap": "reference STA, 9 corners: no max-transition and no max-capacitance violations",
    "clocks_covered": "reference STA: no unclocked register pins and no unconstrained endpoints",
    "gl_tests": "gate-level check on the final netlist passes",
}


def copy_submission(work, design, spec):
    """Overlay editable files/dirs from the submission. Only regular files; no symlinks; size-capped."""
    notes, total = [], 0
    for rel in spec["editable"]:
        src, dst = os.path.join(work, rel), os.path.join(design, rel)
        if os.path.islink(src) or (os.path.exists(src) and not os.path.isfile(src)):
            notes.append(f"{rel}: not a regular file, ignored")
            continue
        if os.path.isfile(src):
            if os.path.getsize(src) > 5_000_000:
                notes.append(f"{rel}: larger than 5 MB, ignored")
                continue
            shutil.copyfile(src, dst)
        elif os.path.exists(dst) and rel != "config.json":
            os.remove(dst)  # deleting an optional editable file is a valid submission
    for rel in spec.get("editable_dirs", []):
        src, dst = os.path.join(work, rel), os.path.join(design, rel)
        if not os.path.isdir(src) or os.path.islink(src):
            notes.append(f"{rel}/: missing in the submission, the starting version is used")
            continue
        shutil.rmtree(dst, ignore_errors=True)
        for root, dirs, files in os.walk(src):
            dirs[:] = [d for d in dirs if not os.path.islink(os.path.join(root, d))]
            for f in files:
                p = os.path.join(root, f)
                if os.path.islink(p) or not os.path.isfile(p):
                    continue
                total += os.path.getsize(p)
                if total > 20_000_000:
                    notes.append(f"{rel}/: more than 20 MB, the rest is ignored")
                    return notes
                q = os.path.join(dst, os.path.relpath(p, src))
                os.makedirs(os.path.dirname(q), exist_ok=True)
                shutil.copyfile(p, q)
    return notes


def as_flow_json(script_args, workdir, timeout, logs=None):
    """Run a grader helper as the flow user; it writes JSON to out.json in workdir."""
    out = os.path.join(workdir, "out.json")
    log = os.path.join(workdir, "helper.log")
    r = runner.run_as([sys.executable, *script_args, "--out", out], workdir, user=FLOW_USER, timeout=timeout, log=log)
    if logs:
        shutil.copy(log, os.path.join(logs, os.path.basename(workdir) + ".log"))
    try:
        return json.load(open(out)), r
    except (OSError, ValueError):
        return {"ok": False, "error": f"helper failed (rc={r['rc']}, timed_out={r['timed_out']})"}, r


def finite(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("spec")
    ap.add_argument("--work", default="/work")
    ap.add_argument("--out", default="/logs/verifier")
    ap.add_argument("--grade-dir", default="/grade")
    a = ap.parse_args()
    spec = json.load(open(a.spec))
    T = os.path.dirname(os.path.abspath(a.spec))
    G = a.grade_dir
    os.makedirs(a.out, exist_ok=True)
    t_start = time.time()
    items, info, rep = {}, {}, {"task": spec["task"], "family": spec["family"], "notes": []}

    def finish():
        reward = 1 if items and all(items.values()) else 0
        flat = {"reward": reward, **{k: int(v) for k, v in items.items()},
                **{k: v for k, v in info.items() if finite(v)}, "grade_wall_s": round(time.time() - t_start, 1)}
        rep.update({"reward": reward, "items": items, "item_doc": {k: ITEM_DOC[k] for k in items}, "metrics": info})
        json.dump(rep, open(os.path.join(a.out, "report.json"), "w"), indent=1, default=str)
        lines = [f"# {spec['task']}: reward {reward}", "", "| item | pass | rule |", "|---|---|---|"]
        lines += [f"| {k} | {'yes' if v else 'NO'} | {ITEM_DOC[k]} |" for k, v in items.items()]
        lines += ["", "| metric | value |", "|---|---|"] + [f"| {k} | {v} |" for k, v in info.items()]
        if rep["notes"]:
            lines += ["", "Notes:"] + [f"- {n}" for n in rep["notes"]]
        open(os.path.join(a.out, "report.md"), "w").write("\n".join(lines) + "\n")
        json.dump(flat, open(os.path.join(a.out, "reward.json"), "w"), indent=1)
        print("\n".join(lines))
        return 0

    # 1. rebuild the design --------------------------------------------------------------------------------
    shutil.rmtree(G, ignore_errors=True)
    os.makedirs(G)
    design = os.path.join(G, "design")
    shutil.copytree(os.path.join(T, "hidden", "design"), design)
    if not os.path.isdir(a.work):
        rep["notes"].append(f"submission directory {a.work} is missing")
        items["config_ok"] = False
        return finish()
    rep["notes"] += copy_submission(a.work, design, spec)

    # 2. rules -------------------------------------------------------------------------------------------------
    errs = []
    try:
        cfg = json.load(open(os.path.join(design, "config.json")))
    except (OSError, ValueError) as e:
        cfg, errs = None, [f"config.json: cannot parse ({e})"]
    if cfg is not None:
        errs += rules.check_config(cfg, spec["config_rules"], design)
        for f in rules.referenced_sdc_files(cfg, spec["config_rules"]):
            p = os.path.join(design, f)
            errs += rules.check_sdc(p) if os.path.isfile(p) else [f"{f}: referenced by config.json but not submitted"]
    rep["config_errors"] = errs
    items["config_ok"] = not errs
    if errs:
        rep["notes"].append("config rules violated; nothing else was run")
        return finish()

    # helper code the flow user runs (it cannot read /tests)
    lib = os.path.join(G, "lib")
    os.makedirs(lib)
    for f in ("latency.py",):
        shutil.copy(os.path.join(HERE, f), lib)
    subprocess.run(["chown", "-R", f"{FLOW_USER}:{FLOW_USER}", G], check=True)
    subprocess.run(["chown", "-R", "root:root", lib], check=True)
    subprocess.run(["chmod", "-R", "a+rX,go-w", lib], check=True)
    os.chmod(G, 0o755)

    # 3. functional (RTL) --------------------------------------------------------------------------------------
    fn = spec.get("functional", {"kind": "none"})
    chosen_L = None
    if fn["kind"] == "latency":
        orig = os.path.join(G, "original")
        shutil.copytree(os.path.join(T, "hidden", "design"), orig)
        wd = os.path.join(G, "latency_rtl")
        os.makedirs(wd)
        subprocess.run(["chown", "-R", f"{FLOW_USER}:{FLOW_USER}", orig, wd], check=True)
        job = {"mode": "rtl", "ref_dir": orig, "cand_dir": design, "max_latency": fn["max_latency"],
               "runs": fn["runs"], "workdir": wd}
        json.dump(job, open(os.path.join(wd, "job.json"), "w"))
        res, _ = as_flow_json([os.path.join(lib, "latency.py"), "--job", os.path.join(wd, "job.json")], wd,
                              fn.get("timeout_sec", 1800), a.out)
        rep["functional"] = res
        items["functional"] = bool(res.get("ok"))
        chosen_L = res.get("L")
        if chosen_L is not None:
            info["latency_cycles"] = chosen_L
            last = (res.get("tried") or [{}])[-1].get("runs") or []
            info["rtl_ref_x_bits"] = sum(r.get("ref_x_bits") or 0 for r in last)
            info["rtl_checked_bits"] = sum(r.get("checked_bits") or 0 for r in last)
        if not items["functional"]:
            rep["notes"].append("functional check failed; the flow was not run")
            return finish()

    # 4. flow ----------------------------------------------------------------------------------------------------
    fr = runner.run_flow(design, "grade", spec["cores"], timeout=spec["flow_timeout_sec"], user=FLOW_USER,
                         log=os.path.join(G, "flow.log"))
    info.update({"flow_exit": fr["rc"], "flow_wall_s": fr["wall_s"], "flow_timed_out": int(fr["timed_out"])})
    run, top = fr["run"], cfg["DESIGN_NAME"]
    m = metrics.load_metrics(run)
    ff = metrics.final_files(run, top)
    shutil.copy(os.path.join(G, "flow.log"), os.path.join(a.out, "flow.log"))
    if m is not None:
        json.dump(m, open(os.path.join(a.out, "flow_metrics.json"), "w"), indent=1)
    items["flow_ok"] = bool(m is not None and not fr["timed_out"] and all(ff.values()))
    phys = metrics.physical(m)
    info.update({k: v for k, v in phys.items() if v is not None})
    zero = lambda k: phys.get(k) is not None and phys[k] == 0
    items["route_drc"] = items["flow_ok"] and zero("route_drc_errors")
    items["magic_drc"] = items["flow_ok"] and zero("magic_drc_errors")
    items["lvs"] = items["flow_ok"] and zero("lvs_errors")
    items["antenna"] = items["flow_ok"] and zero("antenna_violating_nets")
    if not items["flow_ok"]:
        for k in ("setup", "hold", "slew_cap", "clocks_covered", "gl_tests"):
            items[k] = False
        rep["notes"].append("flow did not finish; signoff items fail")
        return finish()

    # 5a. reference STA (root; reads only netlist/SPEF data and the task's SDC) -----------------------------------
    ref_sdc = os.path.join(T, "hidden", "ref.sdc")
    sta = ref_sta.analyze(run, ref_sdc)
    json.dump(sta, open(os.path.join(a.out, "ref_sta.json"), "w"), indent=1)
    s = sta["all"]
    info.update({"ref_setup_ws_ns": s["ws_setup"], "ref_hold_ws_ns": s["ws_hold"], "ref_setup_vio": s["setup_vio"],
                 "ref_hold_vio": s["hold_vio"], "ref_slew_vio": s["slew_vio"], "ref_cap_vio": s["cap_vio"],
                 "ref_unclocked": s["unclocked"], "ref_unconstrained": s["unconstrained"]})
    ok_ws = lambda v: v is not None and v >= 0
    items["setup"] = ok_ws(s["ws_setup"]) and s["setup_vio"] == 0 and not s["errors"]
    items["hold"] = ok_ws(s["ws_hold"]) and s["hold_vio"] == 0 and not s["errors"]
    items["slew_cap"] = s["slew_vio"] == 0 and s["cap_vio"] == 0 and not s["errors"]
    items["clocks_covered"] = s["unclocked"] == 0 and s["unconstrained"] == 0
    own_warn = metrics.check_setup_warnings(run)
    rep["flow_check_setup"] = own_warn
    info["flow_unclocked"] = own_warn.get("unclocked register/latch pins", 0)

    # 5b. gate-level ---------------------------------------------------------------------------------------------
    gl = spec["gl"]
    orig = os.path.join(G, "original")
    if gl["kind"] == "latency" and not os.path.isdir(orig):
        shutil.copytree(os.path.join(T, "hidden", "design"), orig)
        subprocess.run(["chown", "-R", f"{FLOW_USER}:{FLOW_USER}", orig], check=True)
    if gl["kind"] == "cocotb":
        res, ok = runner.gl_cocotb(design, gl["tests"], ff["pnl"], os.path.join(G, "gl"), user=FLOW_USER,
                                   timeout=gl.get("timeout_sec", 1800))
        rep["gl"] = res
        items["gl_tests"] = ok
        info["gl_testcases"] = sum(v["n"] for v in res.values() if v)
        info["gl_failures"] = sum(len(v["fail"]) for v in res.values() if v) + sum(1 for v in res.values() if not v)
    elif gl["kind"] == "latency":
        wd = os.path.join(G, "latency_gl")
        os.makedirs(wd)
        subprocess.run(["chown", "-R", f"{FLOW_USER}:{FLOW_USER}", wd], check=True)
        job = {"mode": "gl", "ref_dir": orig, "nl": ff["nl"], "top": top,
               "L": chosen_L if chosen_L is not None else gl.get("L", 0),
               "run": gl["run"], "workdir": wd}
        json.dump(job, open(os.path.join(wd, "job.json"), "w"))
        res, _ = as_flow_json([os.path.join(G, "lib", "latency.py"), "--job", os.path.join(wd, "job.json")], wd,
                              gl.get("timeout_sec", 1800), a.out)
        rep["gl"] = res
        items["gl_tests"] = bool(res.get("ok"))
        for k in ("mismatches", "ref_x_bits", "checked_bits"):
            if isinstance(res.get(k), int):
                info[f"gl_{k}"] = res[k]
    return finish()


if __name__ == "__main__":
    sys.exit(main())
