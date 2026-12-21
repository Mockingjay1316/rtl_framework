#!/usr/bin/env python3
"""Draw composite pairs (block A, block B) by a seeded round-robin over a component pool.

The pool is shuffled with the seed, and component i is paired with component (i + offset) mod n. A pair is
kept when its two blocks' standard-cell area together is at most --max-area µm² (from the TT project table)
and it was not drawn before in either order (--exclude-pairs). Each component is then A once and B once.
Writes <a>\\t<b>\\t<area> lines (the format pilot.py reads).

--dedup-by macro (used from v14 on) compares blocks by macro name, case-insensitive and without the shuttle, so
a design taped out on two shuttles (tt08__tt_um_X, ttsky25a__tt_um_X) counts as one: a pair is not drawn again
with the other copy, and a block is not paired with its own copy. The default, component, compares
shuttle__macro names, as draws v2-v13 did (re-running them gives the recorded pairs); research/task_gen/compose/dedup.py
catches the repeats those draws let through before tasks are generated.

usage: pairs.py --pool comps.txt --seed N [--offset 1] [--max-area 40000] [--exclude-pairs f.tsv ...]
                [--exclude-comps name,name] [--dedup-by component|macro] --out pairs.tsv
"""
import argparse, csv, os, random

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, "..", "..", "task_supply", "data", "tt_sky130_projects_full.csv")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pool", required=True, help="one component (shuttle__macro) per line")
    ap.add_argument("--seed", type=int, required=True)
    ap.add_argument("--offset", type=int, default=1)
    ap.add_argument("--max-area", type=float, default=40000)
    ap.add_argument("--exclude-pairs", nargs="*", default=[])
    ap.add_argument("--exclude-comps", default="", help="comma-separated macro names (without tt_um_) to leave out")
    ap.add_argument("--dedup-by", choices=("component", "macro"), default="component")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    key = (lambda c: c) if a.dedup_by == "component" else (lambda c: c.split("__", 1)[-1].replace("tt_um_", "").lower())
    area = {}
    for r in csv.DictReader(open(TABLE)):
        try:
            area[f"{r['shuttle']}__{r['macro']}"] = float(r["stdcell_area"])
        except ValueError:
            pass
    drop = {x.strip().lower() for x in a.exclude_comps.split(",") if x.strip()}
    pool = sorted({l.strip() for l in open(a.pool) if l.strip()})
    pool = [c for c in pool if c in area and c.split("__", 1)[1].replace("tt_um_", "").lower() not in drop]
    seen = set()
    for f in a.exclude_pairs:
        for l in open(f):
            x = l.rstrip("\n").split("\t")
            if len(x) >= 2:
                seen.add(frozenset(map(key, x[:2])))
    rng = random.Random(a.seed)
    rng.shuffle(pool)
    n, out = len(pool), []
    for i in range(n):
        x, y = pool[i], pool[(i + a.offset) % n]
        if key(x) == key(y) or frozenset((key(x), key(y))) in seen:
            continue
        tot = area[x] + area[y]
        if tot <= a.max_area:
            out.append((x, y, round(tot)))
            seen.add(frozenset((key(x), key(y))))
    with open(a.out, "w") as f:
        f.writelines(f"{x}\t{y}\t{t}\n" for x, y, t in out)
    print(f"{n} components, {len(out)} pairs under {a.max_area:g} um2 -> {a.out}")


if __name__ == "__main__":
    main()
