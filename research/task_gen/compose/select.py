#!/usr/bin/env python3
"""Pick valid composite instances from stage-2 records (evaluate.py output).

An instance is valid when an oracle variant (reference SDC, with or without R4) passes the agent's own signoff,
the reference STA and the gate-level tests, and both naive starts (base, base + R4) fail the reference STA.
The oracle is the passing variant with the fewest changes (plain reference SDC, then SDC + R4, then SDC + R7, then
SDC + R5; oracle_R7 and oracle_R5 run only where oracle_R4 failed). R7 = R4 with post-route resizer timing back
on, for instances where R4 leaves only a small hold violation.
Later records override earlier ones (re-runs). Prints one line per instance and, with --tsv, writes a table.

usage: select.py <stage2.jsonl> [<stage2.jsonl> ...] [--stage1 <stage1.jsonl> ...] [--tsv out.tsv]
"""
import argparse, json


def load(paths):
    recs = {}
    for p in paths:
        for l in open(p):
            if l.strip():
                r = json.loads(l)
                recs[(r["name"], r["variant"])] = r
    return recs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("stage2", nargs="+")
    ap.add_argument("--stage1", nargs="*", default=[])
    ap.add_argument("--tsv")
    a = ap.parse_args()
    recs = load(a.stage2)
    s1 = {}
    for p in a.stage1:
        for l in open(p):
            r = json.loads(l)
            if r.get("ok") and r.get("name"):
                s1[r["name"]] = r
    names = sorted({n for n, _ in recs})
    rows = []
    for n in names:
        v = {var: r for (nn, var), r in recs.items() if nn == n}
        ok = lambda r: bool(r and r.get("own", {}).get("pass") and r.get("ref", {}).get("pass") and r.get("gl_ok"))
        ref_fail = lambda r: bool(r) and not r.get("ref", {}).get("pass")
        oracle = next((x for x in ("oracle", "oracle_R4", "oracle_R7", "oracle_R5") if ok(v.get(x))), None)
        naive_fail = ref_fail(v.get("base")) and ref_fail(v.get("base_R4"))
        trap = bool(v.get("base_R4", {}).get("own", {}).get("pass")) and ref_fail(v.get("base_R4"))
        status = "VALID" if oracle and naive_fail else ("no-oracle" if not oracle else "naive-passes")
        o = v.get(oracle or "oracle_R4", {})
        b4 = v.get("base_R4", {}).get("ref", {})
        info = s1.get(n, {})
        rows.append({"name": n, "status": status, "oracle": oracle or "", "oracle_wall_s": o.get("wall_s"),
                     "oracle_ref_setup": o.get("ref", {}).get("ws_setup"), "trap": trap,
                     "base_R4_ref": f"setup {b4.get('ws_setup')} hold {b4.get('ws_hold')} slew {b4.get('slew_vio')}",
                     "a": info.get("a", ""), "b": info.get("b", ""), "pa": info.get("pa"), "pb": info.get("pb")})
        print(f"{status:12s} {n:34s} oracle={oracle or '-':9s} wall={o.get('wall_s')} trap={trap} base_R4: {rows[-1]['base_R4_ref']}")
    if a.tsv:
        keys = list(rows[0]) if rows else []
        with open(a.tsv, "w") as f:
            f.write("\t".join(keys) + "\n")
            for r in rows:
                f.write("\t".join(str(r[k]) for k in keys) + "\n")


if __name__ == "__main__":
    main()
