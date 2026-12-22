#!/usr/bin/env python3
"""Drop selected composite pairs that repeat a committed task's two designs, before generation.

A Tiny Tapeout design is often taped out on more than one shuttle (tt08__tt_um_X and ttsky25a__tt_um_X).
pairs.py's default exclusion compares shuttle__macro names, so a pair drawn again with another shuttle's copy
of a block, in either order, got through, as did a block paired with its own copy. Same-order repeats also
get the same task directory name and would overwrite the committed task. This compares macro names
(case-insensitive, without tt_um_) with every committed compose task's blocks, read from its license files.

usage: dedup.py <select.tsv> --stage1 <stage1.jsonl> --out <filtered.tsv>
"""
import argparse, glob, json, os, re, subprocess, sys

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))


def macro(component):
    return component.split("__", 1)[-1].replace("tt_um_", "").lower()


def committed_pairs():
    """{frozenset of macros: task name} over the compose tasks git tracks."""
    out = subprocess.run(["git", "-C", REPO, "ls-files", "datasets/sky130-pd/compose-*/task.toml"],
                         capture_output=True, text=True, check=True).stdout.split()
    pairs = {}
    for t in out:
        d = os.path.join(REPO, os.path.dirname(t))
        lic = os.listdir(os.path.join(d, "environment", "workspace", "licenses"))
        a = [re.sub(r"\.LICENSE$", "", f[2:]) for f in lic if f.startswith("a_")]
        b = [re.sub(r"\.LICENSE$", "", f[2:]) for f in lic if f.startswith("b_")]
        if len(a) == 1 and len(b) == 1:
            pairs[frozenset((macro(a[0]), macro(b[0])))] = os.path.basename(d)
        else:
            sys.exit(f"{d}: cannot read its two blocks from the license files")
    return pairs


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("select")
    ap.add_argument("--stage1", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    blocks = {}
    for l in open(a.stage1):
        r = json.loads(l)
        if "name" in r:  # a pair compose.py rejects has no instance name (and no select row)
            blocks[r["name"]] = (r["a"], r["b"])
    seen = committed_pairs()
    rows = open(a.select).read().splitlines()
    keep, dropped = rows[:1], 0
    for row in rows[1:]:
        name = row.split("\t")[0]
        x, y = blocks[name]
        k = frozenset((macro(x), macro(y)))
        if macro(x) == macro(y):
            print(f"drop {name}: {x} and {y} are one design on two shuttles"); dropped += 1
        elif k in seen:
            print(f"drop {name}: {x} + {y} repeats the blocks of {seen[k]}"); dropped += 1
        else:
            keep.append(row)
    open(a.out, "w").write("".join(r + "\n" for r in keep))
    print(f"{len(rows) - 1} rows, {dropped} dropped -> {a.out}")


if __name__ == "__main__":
    main()
