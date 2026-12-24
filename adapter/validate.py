#!/usr/bin/env python3
"""Validate rtlbench tasks through Harbor and record the results in each task.

For every task: the oracle twice (reproducibility), Harbor's nop agent, and every control solution
(task.toml [metadata].expected_rewards). Each run is a separate Harbor job under --jobs-dir. Results go to
<task>/validation.json and to the "Recorded results" section of <task>/README.md.

usage: adapter/validate.py <task dir> [<task dir> ...] [--jobs-dir jobs/validate] [--parallel 4] [--only oracle,nop]
       [--record-as amd64]   (second-machine record, compared with adapter/cross_arch.py)
       [--publish]           (release copies made by adapter/publish.py: README wording without repository paths;
                              tasks outside the repository also need HARBOR_MOUNTS, see adapter/harbor.sh)
"""
import argparse, concurrent.futures as cf, datetime, glob, json, os, platform, re, subprocess, sys, time

ADAPTER = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(ADAPTER)
sys.path.insert(0, ADAPTER)
from families.common import BASE_IMAGE, VALIDATION_BEGIN, VALIDATION_END  # noqa: E402

VALIDATION_BEGIN_PUB = "<!-- validation:begin -->"  # release copies (adapter/publish.py)

VOLATILE = ("wall_s", "grade_wall_s", "flow_wall_s")


def expected(task):
    txt = open(os.path.join(task, "task.toml")).read()
    m = re.search(r"^expected_rewards\s*=\s*\{(.*)\}\s*$", txt, re.M)
    return {k.strip(): float(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d.]+)", m.group(1))}


def run_one(task, label, agent, solution, jobs_dir):
    name = os.path.basename(task.rstrip("/"))
    job = f"{name}__{label}__{datetime.datetime.now().strftime('%Y%m%d-%H%M%S')}"
    inside = os.path.abspath(task).startswith(REPO + os.sep)
    cmd = [os.path.join(ADAPTER, "harbor.sh"), "run", "-p", os.path.relpath(task, REPO) if inside else task, "-a", agent,
           "-e", "docker",
           "--jobs-dir", jobs_dir, "--job-name", job, "-n", "1"]
    if solution:
        cmd += ["--ae", f"SOLUTION={solution}"]
    t0 = time.time()
    p = subprocess.run(cmd, cwd=REPO, capture_output=True, text=True)
    wall = round(time.time() - t0, 1)
    os.makedirs(os.path.join(REPO, jobs_dir, job), exist_ok=True)
    open(os.path.join(REPO, jobs_dir, job, "harbor_cli.log"), "w").write(p.stdout + p.stderr)
    rj = sorted(glob.glob(os.path.join(REPO, jobs_dir, job, "*", "verifier", "reward.json")))
    rec = {"label": label, "agent": agent, "solution": solution or "", "job": os.path.join(jobs_dir, job),
           "harbor_exit": p.returncode, "wall_s": wall}
    if rj:
        r = json.load(open(rj[0]))
        rec["reward"] = r.get("reward")
        rec["result"] = r
        rep = os.path.join(os.path.dirname(rj[0]), "report.json")
        if os.path.exists(rep):
            rec["config_errors"] = json.load(open(rep)).get("config_errors", [])
    else:
        rec["reward"] = None
        rec["error"] = (p.stdout + p.stderr)[-1500:]
    return rec


TOOLCHAIN = {}


def toolchain_id(task):
    """Image id of a release task's toolchain stage (environment/Dockerfile --target toolchain; cached after the first)."""
    if "id" not in TOOLCHAIN:
        p = subprocess.run(["docker", "build", "-q", "--target", "toolchain", "-f", os.path.join(task, "environment", "Dockerfile"),
                            task], capture_output=True, text=True, check=True)
        TOOLCHAIN["id"] = p.stdout.strip()
    return TOOLCHAIN["id"]


def image_id(tag):
    p = subprocess.run(["docker", "image", "inspect", "-f", "{{.Id}}", tag], capture_output=True, text=True)
    return p.stdout.strip()


def fmt(v):
    if isinstance(v, float):
        return f"{v:.4f}".rstrip("0").rstrip(".") if abs(v) < 1e4 else f"{v:.4g}"
    return str(v)


def record(task, runs, record_as=None, publish=False):
    exp = expected(task)
    oracles = [r for r in runs if r["label"].startswith("oracle")]
    same = None
    if len(oracles) >= 2 and all(r.get("result") for r in oracles):
        a, b = oracles[0]["result"], oracles[1]["result"]
        diff = sorted(k for k in set(a) | set(b) if not k.endswith(VOLATILE) and a.get(k) != b.get(k))
        same = {"identical": not diff, "differing_keys": diff}
    if publish:  # Harbor job folders are not part of a release
        runs = [{k: v for k, v in r.items() if k != "job"} for r in runs]
    base = (f"toolchain stage of environment/Dockerfile {toolchain_id(task)}" if publish
            else f"{BASE_IMAGE} {image_id(BASE_IMAGE)}")
    v = {"date": datetime.datetime.now().isoformat(timespec="seconds"), "machine": f"{platform.machine()} {platform.node()}",
         "harbor": "0.29.0 (rtlbench/harbor-runner:0.29.0)", "base_image": base,
         "expected": exp, "runs": runs, "oracle_reproducible": same}
    v["all_as_expected"] = all(r.get("reward") is not None and float(r["reward"]) == exp.get(r["label"].split("#")[0], -1)
                               for r in runs)
    if record_as:  # a second machine's record: own file, README untouched (see adapter/cross_arch.py)
        json.dump(v, open(os.path.join(task, f"validation_{record_as}.json"), "w"), indent=1)
        return v
    json.dump(v, open(os.path.join(task, "validation.json"), "w"), indent=1)
    keys = ["setup", "hold", "slew_cap", "clocks_covered", "route_drc", "magic_drc", "lvs", "antenna", "gl_tests"]
    if publish:
        head = [f"Validated {v['date']} on {v['machine']} with Harbor 0.29.0, in this layout: the oracle twice, Harbor's",
                f"nop agent and every control, each a separate Harbor trial, with toolchain image `{toolchain_id(task)[:19]}`",
                "(the toolchain stage of the Dockerfiles). Raw records: `validation.json`."]
    else:
        head = [f"Validated {v['date']} on {v['machine']} with Harbor 0.29.0 (`adapter/validate.py`); base image",
                f"`{BASE_IMAGE}` = `{image_id(BASE_IMAGE)[:19]}`. Raw records: `validation.json`; Harbor jobs under `jobs/validate/`",
                "(not committed)."]
    lines = head + ["",
             "| run | expected | reward | failing items | ref setup WS (ns) | ref hold WS (ns) | ref slew/cap vio | flow (s) | verifier (s) |",
             "|---|---|---|---|---|---|---|---|---|"]
    for r in runs:
        res = r.get("result", {})
        fails = [k for k in ["config_ok", "functional", "flow_ok"] + keys if k in res and not res[k]]
        lab = r["label"].split("#")[0]
        lines.append(f"| `{r['label']}` | {fmt(exp.get(lab))} | {fmt(r.get('reward'))} | {', '.join(fails) or '–'} | "
                     f"{fmt(res.get('ref_setup_ws_ns', '–'))} | {fmt(res.get('ref_hold_ws_ns', '–'))} | "
                     f"{fmt(res.get('ref_slew_vio', '–'))}/{fmt(res.get('ref_cap_vio', '–'))} | "
                     f"{fmt(res.get('flow_wall_s', '–'))} | {fmt(res.get('grade_wall_s', '–'))} |")
    if same is not None:
        lines += ["", "Reproducibility: the two oracle runs give " +
                  ("**identical** values for every reward key except wall times." if same["identical"]
                   else f"different values for {same['differing_keys']}.")]
    if oracles and oracles[0].get("result"):
        o = oracles[0]["result"]
        lines += ["", "Oracle details: " + ", ".join(f"`{k}` = {fmt(o[k])}" for k in sorted(o)
                                                     if k not in keys and k not in ("reward",) and not k.endswith(VOLATILE)
                                                     and k not in ("config_ok", "functional", "flow_ok"))]
    lines += ["", "All runs as expected: **" + ("yes" if v["all_as_expected"] else "NO") + "**."]
    rd = os.path.join(task, "README.md")
    txt = open(rd).read()
    begin = VALIDATION_BEGIN_PUB if publish else VALIDATION_BEGIN
    i, j = txt.index(begin) + len(begin), txt.index(VALIDATION_END)
    if publish:  # keep the earlier cross-machine line (its raw record, validation_amd64.json, stays)
        lines += sum((["", x] for x in txt[i:j].split("\n") if x.startswith("Cross-machine check")), [])
    open(rd, "w").write(txt[:i] + "\n" + "\n".join(lines) + "\n" + txt[j:])
    return v


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tasks", nargs="+")
    ap.add_argument("--jobs-dir", default="jobs/validate")
    ap.add_argument("--parallel", type=int, default=4)
    ap.add_argument("--only", default="")
    ap.add_argument("--record-as", help="write <task>/validation_<NAME>.json instead of validation.json + README")
    ap.add_argument("--publish", action="store_true", help="README wording for release copies (adapter/publish.py)")
    a = ap.parse_args()
    plan = []
    for t in a.tasks:
        t = os.path.abspath(t)
        exp = expected(t)
        items = [("oracle#1", "oracle", None), ("oracle#2", "oracle", None), ("nop", "nop", None)]
        items += [(k, "oracle", k) for k in exp if k not in ("oracle", "nop")]
        if a.only:
            items = [x for x in items if x[0].split("#")[0] in a.only.split(",") or x[0] in a.only.split(",")]
        plan += [(t, *x) for x in items]
    results = {t: [] for t in {p[0] for p in plan}}
    with cf.ThreadPoolExecutor(a.parallel) as ex:
        futs = {ex.submit(run_one, t, lab, ag, sol, a.jobs_dir): (t, lab) for t, lab, ag, sol in plan}
        for f in cf.as_completed(futs):
            t, lab = futs[f]
            r = f.result()
            results[t].append(r)
            print(f"{os.path.basename(t)} {lab}: reward {r.get('reward')} ({r['wall_s']} s)", flush=True)
    order = lambda r: (0 if r["label"].startswith("oracle") else 1 if r["label"] == "nop" else 2, r["label"])
    for t, runs in results.items():
        v = record(t, sorted(runs, key=order), a.record_as, a.publish)
        print(os.path.basename(t), "all as expected:", v["all_as_expected"], "reproducible:", v["oracle_reproducible"])


if __name__ == "__main__":
    main()
