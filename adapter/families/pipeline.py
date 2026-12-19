"""Family "pipeline": a Tiny Tapeout tile that cannot meet a tightened clock with any flow settings (zero-wire
synthesis bound < 0, research/task_gen/classify/bound_sta.py), relaxed by allowing L extra cycles of latency.
The agent may rewrite the RTL and change flow-tuning keys. Oracle: the original RTL with L output register
stages retimed into the logic by ABC (research/task_gen/pipeline/make_oracle.py), plus a flow recipe."""
import json, os
from . import recipes, sdc, texts, tt
from .common import CORES


def build(a):
    cfg0, files = tt.load(a.design)
    top = cfg0["DESIGN_NAME"]
    short = top.replace("tt_um_", "").lower()
    P = float(a.period)
    L = a.max_latency
    name = a.name or f"pipeline-{short}-{P:g}ns-l{L}"
    url, sha = tt.git_origin(a.design)
    cfg = {**cfg0, "CLOCK_PERIOD": P}
    files["config.json"] = json.dumps(cfg, indent=1) + "\n"
    ref = sdc.base_sdc(cfg, f"{name} ({top})")
    original = {k: v for k, v in files.items() if k == "config.json" or k.startswith("src/")}
    s1, s2, s3 = texts.hidden_seed(), texts.hidden_seed(), texts.hidden_seed()
    flow_cap = max(600, int(4 * a.oracle_flow_sec))
    spec = {
        "task": name, "family": "pipeline", "cores": CORES, "flow_timeout_sec": flow_cap,
        "editable": ["config.json"], "editable_dirs": ["src"],
        "config_rules": {"start": cfg, "path_keys": {}, "rtl_keys": ["VERILOG_FILES", "VERILOG_INCLUDE_DIRS"]},
        "functional": {"kind": "latency", "max_latency": L, "timeout_sec": 1800,
                       "runs": [{"cycles": 20000, "seed": s1, "reset_every": 0},
                                {"cycles": 20000, "seed": s2, "reset_every": 1000}]},
        "gl": {"kind": "latency", "run": {"cycles": 4000, "seed": s3, "reset_every": 0}, "timeout_sec": 1200},
    }
    public = {k: v for k, v in spec.items() if k not in ("functional", "gl")}
    public.update({
        "functional": {"kind": "latency", "max_latency": L,
                       "public_runs": [{"cycles": 20000, "seed": 1, "reset_every": 0},
                                       {"cycles": 20000, "seed": 2, "reset_every": 1000}]},
        "gl": {"kind": "latency", "public_run": {"cycles": 2000, "seed": 3, "reset_every": 0}},
        "public_ref_sdc": "/opt/task/reference.sdc"})
    pub_files = {"reference.sdc": ref, **{f"original/{k}": v for k, v in original.items()}}

    def sol(src_v, recipe):
        c = recipes.apply({**cfg, "VERILOG_FILES": ["dir::src/pipe.v"]}, recipe)
        return {"config.json": json.dumps(c, indent=1) + "\n", "src/pipe.v": ("copy", src_v)}
    sols = {"oracle": sol(a.oracle_rtl, a.oracle_recipe)}
    controls = {}
    for spec_c in a.controls:  # name=path/to/pipe.v:RECIPE
        cname, rest = spec_c.split("=", 1)
        path, rec = rest.rsplit(":", 1)
        sols[cname] = sol(path, rec)
        controls[cname] = {"what": a.control_doc.get(cname, cname) + f", recipe {rec}", "expected": 0}
    bound = a.bound_note
    stages = (f"{L} output register stages" if a.oracle_kind == "ret" else
              f"one fixed input register stage plus {L - 1} output register stage{'s' if L > 2 else ''} (only the latter retimed)")
    instruction = f"""# Pipeline a Tiny Tapeout design to run at {P:g} ns: `{top}`

You own the implementation of a Tiny Tapeout user design (one 1x1 tile, SKY130A, `sky130_fd_sc_hd`, LibreLane
3.0.17). The product now needs it to run with a {P:g} ns clock ({1000 / P:.0f} MHz). The current RTL cannot meet
that: {bound} The specification allows up to **{L} extra clock cycles of latency**. Deliver RTL and a flow
configuration that pass signoff at {P:g} ns.

## Behaviour you must keep
Your design must behave exactly like the original RTL (kept read-only in `/opt/task/original/src`) with **all**
of its inputs -- `ui_in`, `uio_in`, `ena` and `rst_n` -- delayed by L clock cycles, for one fixed L between 0 and
{L}. That is, after reset and a short warm-up, `uo_out`, `uio_out` and `uio_oe` at every cycle t must equal what
the original produces at cycle t - L. Reset is part of the input stream (it is delayed like the others). The
grader checks this with random simulations (20,000 cycles, also with repeated resets) of your RTL and of the
final gate-level netlist. Every output bit the original drives to 0 or 1 must match (an X from your design
there is a mismatch); bits the original itself leaves X are not compared.

## The design and its constraints
- Top module `{top}` with the standard Tiny Tapeout ports; it must keep that name and those ports.
- Clock `{cfg["CLOCK_PORT"]}`, {P:g} ns. Constraints are LibreLane's standard ones (I/O delay 20% of the period,
  max transition 0.75 ns, max capacitance 0.2 pF, ±5% derate, 0.25 ns clock uncertainty); the exact file the
  grader uses is `/opt/task/reference.sdc`, which is what the flow applies when no SDC file is configured.
- Die area, pin template (`tt_def/`), power grid and routing layers are fixed by the tile.

## What you may change
- Anything under `/work/src` (add, edit or delete Verilog/SystemVerilog files).
- `/work/config.json`: `VERILOG_FILES` / `VERILOG_INCLUDE_DIRS` (lists of `dir::src/...` paths) and flow-tuning
  keys. {texts.RULES_TEXT.format(extra=" (other than the source lists)")}

## How you are graded
The grader takes your `src/` and `config.json`, and scores 1 only if all of these hold, otherwise 0:
- your RTL is latency-L equivalent to the original for some L ≤ {L} (hidden random seeds);
- the full flow (same image, {CORES} cores) finishes, with routing DRC, Magic DRC, LVS and antenna checks at 0;
- static timing of the final layout (extracted parasitics, all 9 corners, `/opt/task/reference.sdc`) has setup
  and hold slack ≥ 0, no max-transition or max-capacitance violations, and no unclocked or unconstrained
  endpoints;
- the final gate-level netlist is latency-L equivalent to the original too.

## Tools
- `equiv` checks your RTL against the original for L = 0..{L} (public seeds) and reports the smallest L that
  works; `equiv --netlist TAG` also checks the final netlist of `runs/TAG`.
- `flow [TAG]` runs LibreLane on `/work/config.json` into `/work/runs/TAG` (default `latest`, about
  {int(round(a.oracle_flow_sec, -1))} s), then prints `check`.
- `check [TAG]` checks the config rules, summarises the run's reports and re-times it as the grader does.
- `gltest [TAG]` runs the gate-level latency check on the run's netlist.
"""
    rubric = [("config_ok", "`config.json` follows the rules (flow-tuning keys and `dir::src/...` source lists only)"),
              ("functional", f"the submitted RTL is latency-L equivalent to the original for the smallest L ≤ {L} that passes two hidden-seed random simulations of 20,000 cycles (one with a reset every 1,000 cycles)")] + \
        texts.RUBRIC_PHYS + texts.RUBRIC_STA + \
        [("gl_tests", "the final gate-level netlist (sky130 functional models, unit delays) is latency-L equivalent to the original in a 4,000-cycle hidden-seed random simulation")]
    return {
        "name": name, "family": "pipeline",
        "title": f"{name}: pipeline `{top}` to close timing at {P:g} ns with ≤ {L} cycles of latency",
        "description": f"Rewrite {top} with up to {L} cycles of added latency so that it passes SKY130 signoff at {P:g} ns.",
        "keywords": ["sky130", "librelane", "signoff", "pipelining", "retiming", "rtl", "tinytapeout"],
        "workspace": files, "public_files": pub_files, "ref_sdc": ref,
        "spec": spec, "public_spec": public, "solutions": sols,
        "instruction": instruction, "rubric": rubric, "controls": controls,
        "tools": ["flow", "check", "gltest", "equiv"],
        "agent_timeout_sec": a.agent_timeout, "verifier_timeout_sec": 2400,
        "timeout_reason": a.timeout_reason,
        "metadata": {"family": "pipeline", "difficulty": "hard", "source_design": top, "source_repo": url or "",
                     "source_commit": sha or "", "license": "Apache-2.0", "clock_period_ns": P, "max_latency": L,
                     "oracle": f"ABC-retimed L={L} + recipe {a.oracle_recipe}",
                     "expected_rewards": {"oracle": 1.0, "nop": 0.0, **{k: 0.0 for k in controls}}},
        "generator_cmd": a.cmd,
        "tools_doc": "`equiv [--netlist TAG]` (latency equivalence vs. the original), `flow [TAG]`, `check [TAG]` (rules + reports + reference STA), `gltest [TAG]`.",
        "objective": f"""The agent gets `{top}` ("{tt.title(a.design)}"), a Tiny Tapeout tile whose original clock is
{float(cfg0["CLOCK_PERIOD"]):g} ns, and must make it pass signoff at {P:g} ns. {bound} So no flow setting can close it:
the RTL has to change. The relaxed specification allows up to {L} cycles of extra latency, which makes the task
feasible (the oracle passes) without making it open-ended: the behaviour is pinned down cycle by cycle by
latency-L equivalence to the original. It tests the expert loop of reading timing reports, locating the critical
logic, inserting and balancing pipeline registers, and then closing the layout with the flow.""",
        "provenance": f"""- Design: Tiny Tapeout project `{top}`, {url} at commit `{sha}` (Apache-2.0; `LICENSE` and
  `info.yaml` kept in the workspace), prepared with `research/task_supply/prep_tt_projects.py`; the only config
  change is `CLOCK_PERIOD` {float(cfg0["CLOCK_PERIOD"]):g} → {P:g}.
- Bound and flow results: `research/task_gen/data/pipeline/` (`LH_bound.jsonl`, `LH_flows.json`, `LH_best.md`) and
  `research/task_gen/README.md` §3.
- Oracle RTL `solution/oracle/src/pipe.v`: `research/task_gen/pipeline/make_oracle.py <design> <out> {L}`
  (Yosys `dfflegalize` + ABC `retime -M 4`; flattened netlist-style Verilog).""",
        "tree_notes": """- `environment/workspace/` is the agent's `/work` at the start; `tests/hidden/design/` is an identical pristine copy
  (it is also the reference for the equivalence checks). `environment/tools/` becomes `/opt/task`: helper
  commands, grader library, public `task.json`, `reference.sdc`, and `original/` (read-only original RTL).
- `tests/spec.json` holds the hidden seeds of the functional and gate-level checks.""",
        "verify_steps": f"""1. copies `tests/hidden/design` to `/grade/design`, replaces `src/` with the submitted `src/` (regular files
   only, ≤ 20 MB) and overlays the submitted `config.json`;
2. checks the config rules (`grader/rules.py`); a violation ends grading with reward 0;
3. as user `flow`: elaborates original and submitted RTL with Yosys (`-DSYNTHESIS`, `proc; flatten`) and runs
   the latency miter (`grader/latency.py`) for L = 0..{L} with the hidden seeds; the smallest passing L is kept
   (none → reward 0, flow not run);
4. runs `librelane ... --run-tag grade config.json` as user `flow`, {CORES} cores, {flow_cap // 60}-minute cap;
5. reads routing DRC, Magic DRC, LVS and antenna counts from `final/metrics.json`;
6. re-times `final/nl` + `final/spef` with `tests/hidden/ref.sdc` (= public `reference.sdc`) at 9 corners;
7. runs the latency miter at the kept L on the final gate-level netlist (sky130 functional models, unit delays,
   200 ns half-period so unit delays settle).""",
        "oracle_doc": f"""The oracle is generated, not hand-written: `make_oracle.py` wraps the original top in {stages}
and lets ABC retime them into the logic (`dfflegalize` to plain DFFs first so synchronous-reset/enable
flops can move; asynchronous-reset flops stay put). The result is latency-{L} equivalent by construction. It is
combined with recipe **{a.oracle_recipe}** ({recipes.DOC[a.oracle_recipe]}). The controls show that the obvious
alternatives fail: the unchanged design (nop) fails setup, and {a.controls_note}.""",
        "oracle_what": f"retimed RTL `src/pipe.v` (latency {L}{', fixed input stage' if a.oracle_kind == 'iret' else ''}) + recipe {a.oracle_recipe}",
        "limitations": f"""- Equivalence is checked by random simulation (hidden seeds, 20,000 RTL cycles, 4,000 gate-level cycles), not
  formally. {a.reset_note}
- {a.slack_note}
- KLayout DRC is off, as in Tiny Tapeout's own hardening config; fanout violations are not graded.""",
    }
