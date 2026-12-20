#!/usr/bin/env python3
"""Compare a task's oracle result on a second machine (validation_<NAME>.json, from validate.py --record-as)
with its main validation record (validation.json), and record the comparison in both validation.json
("cross_machine") and the README's validation section.

Every reward key is compared except wall times; LibreLane, OpenSTA and Icarus are expected to give identical
numbers on arm64 and amd64 for the same image version. When only measurements that are not rubric items differ
(e.g. power_total_w in its last digits), the record says so and gives each one's relative difference.
usage: adapter/cross_arch.py --name amd64 <task dir> [<task dir> ...]
"""
import argparse, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from families.common import VALIDATION_END  # noqa: E402
from validate import VOLATILE  # noqa: E402
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "grader"))
from grade import ITEM_DOC  # noqa: E402

RUBRIC = set(ITEM_DOC) | {"reward"}


def rel(a, b):
    try:
        return abs(a - b) / max(abs(a), abs(b))
    except (TypeError, ZeroDivisionError):
        return None


MARK = "Cross-machine check"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", required=True)
    ap.add_argument("tasks", nargs="+")
    a = ap.parse_args()
    for t in a.tasks:
        vp, op = os.path.join(t, "validation.json"), os.path.join(t, f"validation_{a.name}.json")
        if not (os.path.exists(vp) and os.path.exists(op)):
            print(os.path.basename(t), "missing record"); continue
        v, o = json.load(open(vp)), json.load(open(op))
        mine = next((r for r in v["runs"] if r["label"] == "oracle#1"), None)
        other = next((r for r in o["runs"] if r["label"].startswith("oracle")), None)
        if not (mine and other and mine.get("result") and other.get("result")):
            print(os.path.basename(t), "no oracle result"); continue
        x, y = mine["result"], other["result"]
        diff = sorted(k for k in set(x) | set(y) if not k.endswith(VOLATILE) and x.get(k) != y.get(k))
        cm = {"machine": o["machine"], "date": o["date"], "base_image": o["base_image"], "reward": other.get("reward"),
              "identical": not diff, "differing_keys": {k: [x.get(k), y.get(k)] for k in diff}}
        v["cross_machine"] = {**v.get("cross_machine", {}), a.name: cm}
        json.dump(v, open(vp, "w"), indent=1)
        line = (f"{MARK} ({a.name}): the oracle on {o['machine']} ({o['date'][:10]}, image "
                f"`{o['base_image'].split()[-1][:19]}`) gave reward {other.get('reward')} and "
                + ("**identical** values for every reward key except wall times." if not diff
                   else f"different values for {', '.join(diff)}." if set(diff) & RUBRIC
                   else "identical rubric items and values except " + ", ".join(
                       f"{k} (not a rubric item; relative difference {rel(x.get(k), y.get(k)):.1e})"
                       if rel(x.get(k), y.get(k)) is not None else f"{k} (not a rubric item)" for k in diff) + "."))
        rd = os.path.join(t, "README.md")
        txt = open(rd).read()
        lines = [l for l in txt[:txt.index(VALIDATION_END)].split("\n") if not l.startswith(f"{MARK} ({a.name})")]
        body = "\n".join(lines).rstrip("\n") + "\n\n" + line + "\n"
        open(rd, "w").write(body + txt[txt.index(VALIDATION_END):])
        print(os.path.basename(t), "identical" if not diff else f"DIFF {diff}" if set(diff) & RUBRIC
              else f"rubric identical; measurements differ: {diff}")


if __name__ == "__main__":
    main()
