#!/usr/bin/env python3
"""Grade a task's solution without Harbor: what Harbor's oracle trial does, with plain Docker.

1. builds the task's verifier image from <task>/tests (it bakes /tests, as Harbor does);
2. makes /work = environment/workspace + solution/<name> copied over it (what solution/solve.sh does in the
   agent container);
3. runs the verifier image's /tests/test.sh with /work mounted, under the task's verifier CPU/memory limits
   and --network none, and reads /logs/verifier/reward.json.

Used for the cross-machine check on hosts where Harbor cannot enforce network_mode = "no-network" (its egress
sidecar needs nftables fib support in the host kernel, which WSL2 kernels lack), and for quick debugging.
usage: adapter/direct_grade.py <task dir> [<task dir> ...] [--solution oracle] [--parallel 1]
                               [--record-as NAME]   (writes <task>/validation_NAME.json, like validate.py)
"""
import argparse, concurrent.futures as cf, json, os, shutil, subprocess, sys, tempfile, time, tomllib

ADAPTER = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(ADAPTER)
sys.path.insert(0, ADAPTER)
import validate  # noqa: E402


def grade(task, solution, jobs_dir):
    name = os.path.basename(task.rstrip("/"))
    cfg = tomllib.load(open(os.path.join(task, "task.toml"), "rb"))
    ver = cfg.get("verifier", {})
    env = cfg.get("environment", {})
    cpus = ver.get("cpus", env.get("cpus", 4))
    mem = int(ver.get("memory_mb", env.get("memory_mb", 8192)))
    img = f"rtlbench-direct/{name}:tests"
    label = "oracle#1" if solution == "oracle" else solution
    job = os.path.join(REPO, jobs_dir, f"{name}__{label}__{time.strftime('%Y%m%d-%H%M%S')}")
    os.makedirs(job, exist_ok=True)
    t0 = time.time()
    b = subprocess.run(["docker", "build", "-q", "-t", img, os.path.join(task, "tests")], capture_output=True, text=True)
    rec = {"label": label, "agent": "direct", "solution": "" if solution == "oracle" else solution,
           "job": os.path.relpath(job, REPO)}
    if b.returncode:
        return {**rec, "reward": None, "wall_s": round(time.time() - t0, 1), "error": b.stderr[-1500:]}
    with tempfile.TemporaryDirectory(dir=job) as t:
        work, out = os.path.join(t, "work"), os.path.join(job, "verifier")
        shutil.copytree(os.path.join(task, "environment", "workspace"), work)
        shutil.copytree(os.path.join(task, "solution", solution), work, dirs_exist_ok=True)
        os.makedirs(out, exist_ok=True)
        timeout = int(ver.get("timeout_sec", 2400)) + 300
        try:
            p = subprocess.run(["docker", "run", "--rm", "--network", "none", "--cpus", str(cpus), "--memory", f"{mem}m",
                                "-v", f"{work}:/work", "-v", f"{out}:/logs/verifier", img, "bash", "/tests/test.sh"],
                               capture_output=True, text=True, timeout=timeout)
            open(os.path.join(job, "docker.log"), "w").write(p.stdout + p.stderr)
        except subprocess.TimeoutExpired:
            pass
        # the verifier ran as root: hand the outputs back to the caller, drop the work copy
        subprocess.run(["docker", "run", "--rm", "-v", f"{job}:/j", img, "chown", "-R", f"{os.getuid()}:{os.getgid()}", "/j"],
                       capture_output=True)
    rec["wall_s"] = round(time.time() - t0, 1)
    rj = os.path.join(job, "verifier", "reward.json")
    if os.path.exists(rj):
        r = json.load(open(rj))
        rec.update(reward=r.get("reward"), result=r)
    else:
        rec.update(reward=None, error="no reward.json")
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tasks", nargs="+")
    ap.add_argument("--solution", default="oracle")
    ap.add_argument("--jobs-dir", default="jobs/direct")
    ap.add_argument("--parallel", type=int, default=1)
    ap.add_argument("--record-as")
    a = ap.parse_args()
    tasks = [os.path.abspath(t) for t in a.tasks]
    with cf.ThreadPoolExecutor(a.parallel) as ex:
        futs = {ex.submit(grade, t, a.solution, a.jobs_dir): t for t in tasks}
        for f in cf.as_completed(futs):
            t = futs[f]
            r = f.result()
            print(f"{os.path.basename(t)} {r['label']}: reward {r.get('reward')} ({r['wall_s']} s)", flush=True)
            if a.record_as:
                v = validate.record(t, [r], a.record_as)
                v["runner"] = "adapter/direct_grade.py (docker --network none; Harbor not used on this host)"
                json.dump(v, open(os.path.join(t, f"validation_{a.record_as}.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
