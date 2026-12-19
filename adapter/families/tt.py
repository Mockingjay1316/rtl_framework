"""Reading a prepared Tiny Tapeout project directory (research/task_supply/prep_tt_projects.py output): the
project at its submitted commit plus a LibreLane config.json that reproduces TT's hardening."""
import json, os, re

SKIP_SRC = {"config.json", "config.tcl", "user_config.json"}


def load(d):
    cfg = json.load(open(os.path.join(d, "config.json")))
    files = {"config.json": json.dumps(cfg, indent=1) + "\n"}
    for root, dirs, fs in os.walk(os.path.join(d, "src")):
        for f in fs:
            p = os.path.join(root, f)
            rel = os.path.relpath(p, d)
            if os.path.dirname(rel) == "src" and f in SKIP_SRC:
                continue
            files[rel] = ("copy", p)
    tpl = cfg.get("FP_DEF_TEMPLATE")
    if tpl:
        files[tpl[5:]] = ("copy", os.path.join(d, tpl[5:]))
    for f in ("LICENSE", "info.yaml"):
        if os.path.exists(os.path.join(d, f)):
            files[f] = ("copy", os.path.join(d, f))
    return cfg, files


def git_origin(d):
    import subprocess
    try:
        url = subprocess.run(["git", "-C", d, "remote", "get-url", "origin"], capture_output=True, text=True).stdout.strip()
        sha = subprocess.run(["git", "-C", d, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        return url, sha
    except OSError:
        return None, None


def title(d):
    try:
        info = open(os.path.join(d, "info.yaml")).read()
    except OSError:
        return ""
    m = re.search(r'^\s*description:\s*"([^"]*)"', info, re.M)
    return m.group(1) if m else ""
