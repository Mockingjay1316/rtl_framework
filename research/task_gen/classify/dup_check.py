#!/usr/bin/env python3
"""Is a candidate design already a closure task? By repo and by content.
Each task's README records its source repo, so a candidate whose git remote is already there is a repeat. A copy in
another repo is not caught that way: tt09's Nishanth_RISCV and KoushikCSN_RISCV (closure-koushikcsn_riscv) are the
same 14 RTL files but for the top module's name, and ttsky26b's 8_bit_cpu (IsaiSHL/IEEE_NanoIPN_D1) is ttsky26a's
(wentansu/ECE298A-8-bit-CPU) file for file. So this also hashes the candidate's RTL files (.v/.sv over 200 bytes,
outside test/), with every tt_um_* name replaced by one placeholder, and reports each closure task whose workspace/src
holds at least half of them. Designs built from one template (the VGA playground's hvsync_generator.v and palette.v)
share a file or two; a repeat shares all or nearly all, and a task that holds every one of them is reported as COPY.
Comments and whitespace are ignored: ttsky26b's theandelope_checkers is ttsky26c's urish_rings (closure-urish_rings)
but for the top's name and CRLF line endings in hvsync_generator.v, and ttsky25a's murmann_group
(andreamurillomtz/tt09-decimation_filter) is tt09's (closure-bmurmann_decimation_filter) but for its copyright comment.
usage: dup_check.py [--tasks datasets/sky130-pd] <prepared design dir> [...]
"""
import argparse, glob, hashlib, os, re, subprocess


def norm(b):
    b = re.sub(rb"//[^\n]*", b"", re.sub(rb"/\*.*?\*/", b" ", b, flags=re.S))
    b = re.sub(rb"\s+", b" ", b).strip()
    return hashlib.sha256(re.sub(rb"tt_um_\w+", b"tt_um_X", b)).hexdigest()


def rtl(d):
    fs = glob.glob(f"{d}/**/*.v", recursive=True) + glob.glob(f"{d}/**/*.sv", recursive=True)
    return {norm(open(f, "rb").read()) for f in fs if "/test/" not in f and os.path.getsize(f) > 200}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--tasks", default="datasets/sky130-pd")
    ap.add_argument("dirs", nargs="+")
    a = ap.parse_args()
    known, content = {}, {}
    for t in sorted(os.listdir(a.tasks)):
        p = os.path.join(a.tasks, t, "README.md")
        if not t.startswith("closure-") or not os.path.exists(p):
            continue
        for u in re.findall(r"https://github\.com/[\w.-]+/[\w.-]+", open(p).read()):
            known.setdefault(u.rstrip(".").removesuffix(".git").lower(), set()).add(t)
        content[t] = rtl(os.path.join(a.tasks, t, "environment", "workspace", "src"))
    for d in a.dirs:
        name = os.path.basename(d.rstrip("/"))
        u = subprocess.run(["git", "-C", d, "remote", "get-url", "origin"], capture_output=True, text=True).stdout.strip()
        hits = sorted(known.get(u.removesuffix(".git").lower(), ()))
        mine = rtl(os.path.join(d, "src"))
        same = sorted(((len(mine & h), t) for t, h in content.items() if mine and len(mine & h) >= max(1, len(mine) // 2)), reverse=True)
        copy = [t for n, t in same if n == len(mine)]
        print(name, u or "NO REMOTE", ("DUP " + ",".join(hits)) if hits else "new",
              f"| content: {len(mine)} RTL files" + ("; shared with " + ", ".join(f"{t} ({n})" for n, t in same) if same else "; no task shares half")
              + (" | COPY of " + ", ".join(copy) if copy else ""))


if __name__ == "__main__":
    main()
