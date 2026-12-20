#!/usr/bin/env python3
"""Generate rtlbench Harbor tasks (host Python, standard library only).

  generate.py closure  --design <prepared TT dir> --oracle R4 [--controls R1 ...] --oracle-flow-sec S --out <dataset dir>
  generate.py pipeline --design <prepared TT dir> --period 8 --max-latency 2 --oracle-rtl <pipe.v> --oracle-recipe R1
                       [--control naive2=<pipe.v>:R1 ...] --oracle-flow-sec S --out <dataset dir>
  generate.py compose  --instance <compose instance dir> --comp-a <dir> --comp-b <dir> --oracle R4
                       [--controls R4 ...] --oracle-flow-sec S --out <dataset dir>

Each call writes one task directory <out>/<name>/ (see adapter/README.md for the layout), then
`adapter/validate.py <task>` runs the oracle, nop and controls through Harbor and records the results.
"""
import argparse, os, shlex, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from families import closure, common, compose, pipeline  # noqa: E402


def rel(p):
    """Record source paths relative to the repo when possible (scratch paths are kept as given)."""
    ap = os.path.abspath(p)
    return os.path.relpath(ap, common.REPO) if ap.startswith(common.REPO + os.sep) else p


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="family", required=True)
    for fam in ("closure", "pipeline", "compose"):
        p = sub.add_parser(fam)
        p.add_argument("--out", required=True)
        p.add_argument("--name")
        p.add_argument("--oracle-flow-sec", type=float, required=True,
                       help="wall time of the oracle's flow on a 4-core slot (sets the time limits)")
    c = sub.choices["closure"]
    c.add_argument("--design", required=True); c.add_argument("--oracle", required=True)
    c.add_argument("--controls", nargs="*", default=[]); c.add_argument("--passing-recipes", default="")
    c.add_argument("--fail-note", default="")
    c.add_argument("--oracle-overrides", help="JSON file with the oracle's config overrides (instead of a recipe)")
    c.add_argument("--cls", default="tool-limited", help="classification class of the design")
    c.add_argument("--period", type=float, help="tightened clock period (ns) for the starting config")
    c.add_argument("--origin-note", help="replaces the classification sentence of the objective (ends with ', so the')")
    c.add_argument("--provenance-note", help="replaces the classification line of the provenance")
    c.add_argument("--oracle-note", help="replaces how the oracle was found")
    p = sub.choices["pipeline"]
    p.add_argument("--design", required=True); p.add_argument("--period", type=float, required=True)
    p.add_argument("--max-latency", type=int, required=True); p.add_argument("--oracle-rtl", required=True)
    p.add_argument("--oracle-recipe", required=True); p.add_argument("--control", dest="controls", action="append", default=[])
    p.add_argument("--bound-note", required=True); p.add_argument("--agent-timeout", type=int, default=1800)
    p.add_argument("--timeout-reason", default="RTL pipelining work plus flow iterations: 10 min of flow time + 20 min for RTL")
    p.add_argument("--oracle-kind", choices=["ret", "iret"], default="ret",
                   help="ret: L output stages retimed; iret: one fixed input stage + L-1 retimed stages")
    p.add_argument("--controls-note", default="the naive pipeline (register all inputs and outputs, no retiming) fails "
                   "setup by about 2 ns even with the same recipe")
    p.add_argument("--slack-note", default="The oracle's slack is small (about +0.1 ns): it shows feasibility, not a "
                   "comfortable margin.")
    p.add_argument("--data-note", default="`research/task_gen/data/pipeline/` (`LH_bound.jsonl`, `LH_flows.json`, "
                   "`LH_best.md`) and\n  `research/task_gen/README.md` §3.")
    p.add_argument("--reset-note", default="The original's reset is asynchronous, so the miter also exercises repeated "
                   "resets.")
    m = sub.choices["compose"]
    m.add_argument("--instance", required=True); m.add_argument("--comp-a", required=True)
    m.add_argument("--comp-b", required=True); m.add_argument("--oracle", required=True)
    m.add_argument("--controls", nargs="*", default=[])
    m.add_argument("--oracle-note", default="", help="why this recipe and not a simpler one (README, oracle section)")
    m.add_argument("--data-note", default="pilot results `research/task_gen/data/compose/stage2.jsonl`",
                   help="where this instance's search records are (README provenance)")
    a = ap.parse_args()
    a.cmd = "adapter/generate.py " + " ".join(shlex.quote(rel(x)) if os.path.exists(x) else shlex.quote(x)
                                              for x in sys.argv[1:])
    if a.family == "pipeline":
        a.control_doc = {"naive2": "naive pipeline: register all inputs and all outputs (latency 2), no retiming",
                         "naive3": "naive pipeline with 3 stages"}
    t = {"closure": closure, "pipeline": pipeline, "compose": compose}[a.family].build(a)
    d = common.write_task(a.out, t)
    print(d)


if __name__ == "__main__":
    main()
