#!/usr/bin/env python3
"""Copy a prepared design dir (without runs/) and apply config.json overrides.
usage: make_variant.py <src design dir> <dst design dir> '<json overrides>'"""
import json, os, shutil, sys
src, dst, ov = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
shutil.rmtree(dst, ignore_errors=True)
shutil.copytree(src, dst, ignore=shutil.ignore_patterns("runs", ".git"))
cfg = json.load(open(os.path.join(dst, "config.json")))
cfg.update(ov)
json.dump(cfg, open(os.path.join(dst, "config.json"), "w"), indent=1)
print("variant", dst, sorted(ov))
