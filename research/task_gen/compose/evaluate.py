#!/usr/bin/env python3
"""Composition pilot, stage 2: score every flow run the way the task verifier would.

For each <name>__<variant> run: (1) the flow's own signoff metrics, (2) the final layout re-timed against the
hidden reference SDC at 9 corners (ref_sta.py), (3) gate-level simulation of the three tests on the final
powered netlist. A task instance is valid when the starting config fails and the oracle passes everything.

usage: evaluate.py <pilot dir> <flow runs dir> [--cpuset CPUS] [--gl all|pass]
Writes <pilot dir>/stage2.jsonl and prints a table.
"""
import csv, glob, json, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
COMMON = os.path.realpath(os.path.join(HERE, "..", "common"))
sys.path.insert(0, COMMON)
from rubric import load_metrics, rubric, signature  # noqa: E402
from pilot import junit  # noqa: E402

IMG_TB = "eda-test/sky130-librelane-tb:3.0.17"


def docker(cpuset, mounts, cmd):
    args = ["docker", "run", "--rm", "--network", "none", f"--cpuset-cpus={cpuset}", "--user",
            f"{os.getuid()}:{os.getgid()}", "-e", "HOME=/tmp", "-e", "PDK_ROOT=/opt/pdks"]
    for m in mounts:
        args += ["-v", f"{m}:{m}"]
    return subprocess.run(args + [IMG_TB, "bash", "-c", cmd], capture_output=True, text=True)


def main():
    pilot, runs = os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2])
    reuse = "--fresh" not in sys.argv  # reuse gate-level results already in <run>/gl
    cpuset = sys.argv[sys.argv.index("--cpuset") + 1] if "--cpuset" in sys.argv else "4,9,14,19"
    gl_mode = sys.argv[sys.argv.index("--gl") + 1] if "--gl" in sys.argv else "pass"
    res = {r["design"]: r for r in csv.DictReader(open(os.path.join(runs, "results.tsv")), delimiter="\t")}
    out = open(os.path.join(pilot, "stage2.jsonl"), "a")
    rows = []
    for job, r in sorted(res.items()):
        name, var = job.rsplit("__", 1)
        inst = os.path.join(pilot, "inst", name)
        run = os.path.realpath(os.path.join(runs, "work", job, "runs", "ladder"))
        rec = {"name": name, "variant": var, "exit": r["exit"], "wall_s": float(r["wall_s"])}
        m = load_metrics(run) if os.path.isdir(run) else None
        rb = rubric(m)
        rec["own"] = {k: rb.get(k) for k in ("pass", "setup_ws", "hold_ws", "slew_vio_pins", "cap_vio_pins",
                                             "antenna_nets", "route_drc", "magic_drc", "lvs")}
        if m:
            # what the agent's own run reports about constraint coverage (unclocked registers etc.)
            rec["own_check_setup"] = signature(run).get("check_setup", {})
            jf = os.path.join(os.path.dirname(os.path.dirname(run)), "ref_sta.json")
            p = docker(cpuset, [os.path.dirname(jf), inst, COMMON], f"python3 {COMMON}/ref_sta.py {run} {inst}/ref/ref.sdc --json {jf}")
            rec["ref"] = json.load(open(jf))["all"] if os.path.exists(jf) else {"error": p.stderr[-300:]}
            want_gl = gl_mode == "all" or rec["ref"].get("pass")
            gd = os.path.join(os.path.dirname(os.path.dirname(run)), "gl")
            done = all(os.path.exists(os.path.join(gd, "test", t, "results.xml")) for t in ("a", "b", "fifo"))
            if want_gl and reuse and done:
                rec["gl"] = {t: junit(os.path.join(gd, "test", t, "results.xml")) for t in ("a", "b", "fifo")}
                rec["gl_ok"] = all(v and v["n"] and not v["fail"] for v in rec["gl"].values())
            elif want_gl:
                shutil.rmtree(gd, ignore_errors=True)
                shutil.copytree(os.path.join(inst, "test"), os.path.join(gd, "test"))
                os.symlink(os.path.join(inst, "src"), os.path.join(gd, "src"))
                pnl = glob.glob(os.path.join(run, "final", "pnl", "*.pnl.v"))[0]
                for t in ("a", "b", "fifo"):
                    shutil.copy(pnl, os.path.join(gd, "test", t, "gate_level_netlist.v"))
                docker(cpuset, [gd, inst], f"for t in a b fifo; do (cd {gd}/test/$t && if grep -q COCOTB_TEST_MODULES Makefile; then :; else export PATH=/opt/cocotb19/bin:$PATH; fi && "
                       f"timeout 1800 make SIM=icarus GATES=yes > make_gl.log 2>&1); done")
                rec["gl"] = {t: junit(os.path.join(gd, "test", t, "results.xml")) for t in ("a", "b", "fifo")}
                rec["gl_ok"] = all(v and v["n"] and not v["fail"] for v in rec["gl"].values())
        out.write(json.dumps(rec) + "\n"); out.flush()
        rows.append(rec)
        ref = rec.get("ref", {})
        print(f"{name:34s} {var:10s} wall {rec['wall_s']:6.0f}s | own pass={rec['own'].get('pass')} "
              f"| ref: setup {ref.get('ws_setup')} hold {ref.get('ws_hold')} slew {ref.get('slew_vio')} "
              f"pass={ref.get('pass')} | own check_setup {rec.get('own_check_setup')} | gl={rec.get('gl_ok')}", flush=True)


if __name__ == "__main__":
    main()
