"""Process helpers: run a command (optionally as an unprivileged user, in its own process group, with a wall-clock
cap), run the LibreLane flow, and run cocotb gate-level tests against a run's powered netlist."""
import glob, os, pwd, shutil, signal, subprocess, time
import xml.etree.ElementTree as ET

PDK_ROOT = os.environ.get("PDK_ROOT", "/opt/pdks")
COCOTB19 = "/opt/cocotb19/bin"


def run_as(cmd, cwd, user=None, timeout=None, env=None, log=None):
    """Run cmd (list) in cwd. As root with user= set, drop to that user. Returns dict(rc, wall_s, timed_out)."""
    e = dict(os.environ)
    kw = {}
    if user and os.geteuid() == 0:
        pw = pwd.getpwnam(user)
        kw = {"user": pw.pw_uid, "group": pw.pw_gid, "extra_groups": []}
        e.update({"HOME": pw.pw_dir, "USER": user, "LOGNAME": user})
    e.update(env or {})
    out = open(log, "w") if log else subprocess.DEVNULL
    t0 = time.time()
    p = subprocess.Popen(cmd, cwd=cwd, env=e, stdout=out, stderr=subprocess.STDOUT, start_new_session=True, **kw)
    timed_out = False
    try:
        rc = p.wait(timeout=timeout)
    except subprocess.TimeoutExpired:
        timed_out = True
        os.killpg(p.pid, signal.SIGKILL)
        rc = p.wait()
    if user and os.geteuid() == 0:  # nothing started by the untrusted inputs may outlive the step
        subprocess.run(["pkill", "-KILL", "-u", user], capture_output=True)
    if log:
        out.close()
    return {"rc": rc, "wall_s": round(time.time() - t0, 1), "timed_out": timed_out}


def librelane_cmd(tag, config="config.json"):
    return ["librelane", "--pdk-root", PDK_ROOT, "--pdk", "sky130A", "--scl", "sky130_fd_sc_hd",
            "--run-tag", tag, "--overwrite", config]


def run_flow(design_dir, tag, cores, timeout=None, user=None, log=None):
    r = run_as(librelane_cmd(tag), design_dir, user=user, timeout=timeout,
               env={"_OPENLANE_MAX_CORES": str(cores)}, log=log)
    r["run"] = os.path.join(design_dir, "runs", tag)
    return r


def junit(path):
    if not os.path.exists(path):
        return None
    try:
        cases = ET.parse(path).getroot().findall(".//testcase")
    except ET.ParseError:
        return None
    bad = [c.get("name") for c in cases if c.find("failure") is not None or c.find("error") is not None]
    return {"n": len(cases), "fail": bad}


def cocotb_path(test_dir):
    """PATH for a TT test dir: the image's cocotb 2.x for testbenches written for it (their Makefile sets
    COCOTB_TEST_MODULES, the 2.0 name), cocotb 1.9 for the older TT template (MODULE)."""
    mk = open(os.path.join(test_dir, "Makefile")).read() if os.path.exists(os.path.join(test_dir, "Makefile")) else ""
    base = os.environ["PATH"].replace(COCOTB19 + ":", "")
    return base if "COCOTB_TEST_MODULES" in mk else f"{COCOTB19}:{base}"


def gl_cocotb(design_dir, tests, pnl, workdir, user=None, timeout=1800):
    """Run each cocotb test dir (relative to design_dir, e.g. "test" or "test/a") with GATES=yes against pnl.

    design_dir is copied to workdir (sources and tests only, not runs/), so the test Makefiles' relative source
    paths keep working. Returns {test: {"n": .., "fail": [..]} | None} and an overall ok flag."""
    shutil.rmtree(workdir, ignore_errors=True)
    shutil.copytree(design_dir, workdir, ignore=shutil.ignore_patterns("runs", "sim_build", "results.xml", "*.vcd",
                                                                       "*.fst", "__pycache__"))
    res = {}
    for t in tests:
        td = os.path.join(workdir, t)
        shutil.copy(pnl, os.path.join(td, "gate_level_netlist.v"))
    if user and os.geteuid() == 0:
        subprocess.run(["chown", "-R", f"{user}:{user}", workdir], check=True)
    for t in tests:
        td = os.path.join(workdir, t)
        run_as(["make", "SIM=icarus", "GATES=yes"], td, user=user, timeout=timeout,
               env={"PATH": cocotb_path(td), "PDK_ROOT": PDK_ROOT}, log=os.path.join(td, "make_gl.log"))
        res[t] = junit(os.path.join(td, "results.xml"))
    ok = all(v is not None and v["n"] > 0 and not v["fail"] for v in res.values())
    return res, ok


def find_run_file(run, sub, top):
    g = sorted(glob.glob(os.path.join(run, "final", sub, f"{top}.*")))
    return g[0] if g else None
