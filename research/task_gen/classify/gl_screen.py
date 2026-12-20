#!/usr/bin/env python3
"""Gate-level screen for a candidate oracle flow, before a task is generated from it.

The closure grader's `gl_tests` item simulates the flow's final netlist against the original RTL (the latency
miter of adapter/grader/latency.py at L = 0, 4,000 cycles, hidden seed). Three designs reached validation with an
oracle netlist that fails it (rejunity_vga_logo, sandsim_Alden_G878, ultra_tiny_cpu): their RTL leaves state
uninitialized, and RTL and gate-level simulation resolve it differently. This runs the same check on a finished
flow, with a few seeds, so such a design is caught before generation.

usage: gl_screen.py [--seeds 3] [--cpus 0-19] <flow work dir> [...]
  a flow work dir is <pipe_search work>/flows/work/<design>__orig__P<clock>__<recipe>; prints one JSON line each
"""
import argparse, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
GRADER = os.path.realpath(os.path.join(HERE, "..", "..", "..", "adapter", "grader"))
IMG = os.environ.get("EDA_IMAGE", "rtlbench/sky130-eda:3.0.17-r1")
SCRIPT = """import json, sys, tempfile
sys.path.insert(0, "/grader")
import latency
ref, nl, top, seeds = sys.argv[1], sys.argv[2], sys.argv[3], [int(x) for x in sys.argv[4].split(",")]
rc = json.load(open(ref + "/config.json"))
out = []
for s in seeds:
    with tempfile.TemporaryDirectory() as t:
        r = latency.check_gl(ref, rc, nl, top, 0, {"cycles": 4000, "seed": s, "reset_every": 0}, t)
    out.append({k: r.get(k) for k in ("ok", "mismatches", "ref_x_bits", "checked_bits", "error")} | {"seed": s,
               "first": (r.get("first") or [None])[0]})
print(json.dumps(out))
"""


def screen(job_dir, seeds, cpus):
    job_dir = os.path.abspath(job_dir)
    work = job_dir.split(os.sep + "flows" + os.sep + "work" + os.sep)[0]
    job = os.path.basename(job_dir)
    design = job.split("__orig__")[0]
    ref = os.path.join(work, "var", design, "orig")
    top = json.load(open(os.path.join(ref, "config.json")))["DESIGN_NAME"]
    nl = os.path.join(job_dir, "runs", "ladder", "final", "nl", f"{top}.nl.v")
    if not os.path.exists(nl):
        return {"job": job, "ok": False, "error": "no final netlist"}
    script = os.path.join(work, "gl_screen_check.py")
    open(script, "w").write(SCRIPT)
    cmd = ["docker", "run", "--rm", "--network", "none", "--user", f"{os.getuid()}:{os.getgid()}", "-e", "HOME=/tmp",
           "--cpuset-cpus", cpus, "-v", f"{work}:{work}", "-v", f"{GRADER}:/grader:ro", IMG,
           "python3", script, ref, nl, top, ",".join(map(str, seeds))]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=1800)
    try:
        runs = json.loads(p.stdout.strip().splitlines()[-1])
    except Exception:
        return {"job": job, "ok": False, "error": (p.stderr or p.stdout)[-300:]}
    return {"job": job, "ok": all(r.get("ok") for r in runs), "runs": runs}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dirs", nargs="+")
    ap.add_argument("--seeds", type=int, default=3)
    ap.add_argument("--cpus", default="0-19")
    a = ap.parse_args()
    seeds = [1000003 * (i + 1) % 2**31 for i in range(a.seeds)]
    bad = 0
    for d in a.dirs:
        r = screen(d, seeds, a.cpus)
        bad += not r["ok"]
        print(json.dumps(r))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
