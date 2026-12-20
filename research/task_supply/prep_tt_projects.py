#!/usr/bin/env python3
"""Clone selected Tiny Tapeout projects at their submitted commit and write a LibreLane config.json
that reproduces TT's hardening setup (project src/config.json + tile DIE_AREA + pin DEF template +
power pins + RT_MAX_LAYER met4), as tt-support-tools librelane_user_config() does.

usage: prep_tt_projects.py <projects.csv> <tt-support-tools dir> <out dir> <shuttle/macro> [...]"""
import csv, json, os, re, shutil, subprocess, sys
rows = {f'{r["shuttle"]}/{r["macro"]}': r for r in csv.DictReader(open(sys.argv[1]))}
tools, out = sys.argv[2], sys.argv[3]
tiles_yaml = open(os.path.join(tools, "tech/sky130A/tile_sizes.yaml")).read()
tile_sizes = dict(re.findall(r'^(\S+):\s*"([^"]+)"', tiles_yaml, re.M))
os.makedirs(out, exist_ok=True)
for key in sys.argv[4:]:
    r = rows[key]; name = key.replace("/", "__"); d = os.path.join(out, name)
    if os.path.exists(os.path.join(d, "config.json")):
        print("exists", name); continue
    shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    git = lambda *a: subprocess.run(["git", "-C", d, *a], check=True, capture_output=True, text=True)
    try:
        git("init", "-q"); git("remote", "add", "origin", r["repo"])
        git("-c", "protocol.version=2", "fetch", "-q", "--depth", "1", "origin", r["commit"])
        git("checkout", "-q", "FETCH_HEAD")
    except subprocess.CalledProcessError as e:
        print("CLONE_FAIL", name, e.stderr[:200]); continue
    # A repo without the TT layout this reproduces (info.yaml with top_module / source_files / tiles, and
    # src/config.json, e.g. older shuttles' config.tcl) is skipped, not fatal
    try:
        info = open(os.path.join(d, "info.yaml")).read()
        top = re.search(r'^\s*top_module:\s*"?([^"#\s]+)', info, re.M).group(1)
        blk = re.search(r'source_files:\s*\n((?:\s*-.*\n?|\s*#.*\n)+)', info)
        srcs = [s.strip().strip('"\'') for s in re.findall(r'^\s*-\s*(.+?)\s*(?:#.*)?$', blk.group(1), re.M)]
        tiles = re.search(r'^\s*tiles:\s*"?([0-9x]+|micro)', info, re.M).group(1)
        cfg = json.load(open(os.path.join(d, "src", "config.json")))
    except (OSError, AttributeError, ValueError) as e:
        print("LAYOUT_SKIP", name, type(e).__name__, str(e)[:120]); continue
    cfg = {k: v for k, v in cfg.items() if k != "//"}
    def_dir = os.path.join(d, "tt_def"); shutil.copytree(os.path.join(tools, "tech/sky130A/def"), def_dir, dirs_exist_ok=True)
    # Paths in the project's config are relative to src/; rebase dir:: paths onto src/
    def rebase(v):
        if isinstance(v, str) and v.startswith("dir::"): return "dir::src/" + v[5:]
        if isinstance(v, list): return [rebase(x) for x in v]
        return v
    cfg = {k: rebase(v) for k, v in cfg.items()}
    cfg.update({
        "DESIGN_NAME": top,
        "VERILOG_FILES": [f"dir::src/{s}" for s in srcs],
        "DIE_AREA": [float(x) for x in tile_sizes[tiles].split()],
        "FP_DEF_TEMPLATE": f"dir::tt_def/tt_block_{tiles}_pg.def",
        "VDD_PIN": "VPWR", "GND_PIN": "VGND", "RT_MAX_LAYER": "met4",
    })
    json.dump(cfg, open(os.path.join(d, "config.json"), "w"), indent=1)
    print("ok", name, top, tiles, len(srcs), "CLOCK_PERIOD", cfg.get("CLOCK_PERIOD"))
