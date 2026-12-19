#!/usr/bin/env python3
"""Composition pilot, stage 1: compose pairs, check the three RTL tests, and write flow variants.

usage: pilot.py <pairs.tsv> <components dir> <out dir> [--cpuset CPUS]
  pairs.tsv: A<TAB>B<TAB>area_um2 per line (component dir names under <components dir>)
For every pair that composes and passes its RTL tests, writes <out>/flows/<name>__{base,base_R4,oracle,oracle_R4}/
(the flow variants) and appends the names to <out>/flows/jobs.txt. Results go to <out>/stage1.jsonl.
"""
import json, os, shutil, subprocess, sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
IMG_TB = "eda-test/sky130-librelane-tb:3.0.17"
sys.path.insert(0, os.path.join(HERE, "..", "classify"))
from make_jobs import R4  # noqa: E402  (the "repair last" recipe: the baked-in tool-quirk fix)


def junit(path):
    if not os.path.exists(path):
        return None
    cases = ET.parse(path).getroot().findall(".//testcase")
    bad = [c.get("name") for c in cases if c.find("failure") is not None or c.find("error") is not None]
    return {"n": len(cases), "fail": bad}


def run_tests(inst_dir, cpuset, gates=False, timeout=900):
    cmd = ("for t in a b fifo; do (cd test/$t && rm -rf sim_build results.xml && if grep -q COCOTB_TEST_MODULES Makefile; then :; else export PATH=/opt/cocotb19/bin:$PATH; fi && "
           f"timeout {timeout} make SIM=icarus {'GATES=yes' if gates else ''} > make_{'gl' if gates else 'rtl'}.log 2>&1); done")
    subprocess.run(["docker", "run", "--rm", "--network", "none", f"--cpuset-cpus={cpuset}",
                    "--user", f"{os.getuid()}:{os.getgid()}", "-e", "HOME=/tmp", "-v", f"{inst_dir}:/d", "-w", "/d",
                    IMG_TB, "bash", "-c", cmd], capture_output=True)
    return {t: junit(os.path.join(inst_dir, "test", t, "results.xml")) for t in ("a", "b", "fifo")}


def ok(res):
    return all(r is not None and r["n"] > 0 and not r["fail"] for r in res.values())


def main():
    pairs, comps, out = sys.argv[1], os.path.abspath(sys.argv[2]), os.path.abspath(sys.argv[3])
    cpuset = sys.argv[sys.argv.index("--cpuset") + 1] if "--cpuset" in sys.argv else "4,9,14,19"
    os.makedirs(os.path.join(out, "inst"), exist_ok=True); os.makedirs(os.path.join(out, "flows"), exist_ok=True)
    log = open(os.path.join(out, "stage1.jsonl"), "a")
    jobs = open(os.path.join(out, "flows", "jobs.txt"), "a")
    for ln in open(pairs):
        if not ln.strip():
            continue
        A, B, area = ln.split("\t")[:3]
        tmp = os.path.join(out, "inst", "_tmp")
        p = subprocess.run([sys.executable, os.path.join(HERE, "compose.py"), os.path.join(comps, A), os.path.join(comps, B),
                            tmp, "--area", area.strip()], capture_output=True, text=True)
        try:
            r = json.loads(p.stdout.strip().splitlines()[-1])
        except Exception:
            r = {"ok": False, "reason": "compose crashed: " + p.stderr[-300:]}
        rec = {"a": A, "b": B, **r}
        if r.get("ok"):
            inst = os.path.join(out, "inst", r["name"])
            shutil.rmtree(inst, ignore_errors=True); os.rename(tmp, inst)
            rec["rtl_tests"] = run_tests(inst, cpuset)
            rec["rtl_ok"] = ok(rec["rtl_tests"])
            if rec["rtl_ok"]:
                cfg = json.load(open(os.path.join(inst, "config.json")))
                patch = json.load(open(os.path.join(inst, "oracle", "config.patch.json")))
                for var, ov in (("base", {}), ("base_R4", R4), ("oracle", patch), ("oracle_R4", {**R4, **patch})):
                    vd = os.path.join(out, "flows", f"{r['name']}__{var}")
                    shutil.rmtree(vd, ignore_errors=True)
                    shutil.copytree(inst, vd, ignore=shutil.ignore_patterns("test"))
                    json.dump({**cfg, **ov}, open(os.path.join(vd, "config.json"), "w"), indent=1)
                    jobs.write(f"{r['name']}__{var}\n"); jobs.flush()
        log.write(json.dumps(rec) + "\n"); log.flush()
        print(A, B, "->", r.get("name"), "compose" if r.get("ok") else r.get("reason"),
              "rtl_ok" if rec.get("rtl_ok") else rec.get("rtl_tests", ""), flush=True)


if __name__ == "__main__":
    main()
