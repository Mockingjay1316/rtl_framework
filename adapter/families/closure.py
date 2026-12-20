"""Family "closure": a Tiny Tapeout tile whose starting LibreLane config fails signoff; fixed RTL, fixed
constraints (LibreLane base.sdc), fixed tile. The agent may change flow-tuning keys of config.json only.
Oracle: the recipe from the failure classification that makes it pass (research/task_gen/README.md §1)."""
import json
from . import recipes, sdc, texts, tt
from .common import CORES


def build(a):
    cfg, files = tt.load(a.design)
    top = cfg["DESIGN_NAME"]
    short = top.replace("tt_um_", "").lower()
    name = a.name or f"closure-{short}"
    url, sha = tt.git_origin(a.design)
    lic = tt.require_license(a.design)
    tt_period = float(cfg["CLOCK_PERIOD"])
    if a.period:  # a tightened clock (the clock-tightening search), not the TT project's own
        cfg["CLOCK_PERIOD"] = int(a.period) if a.period == int(a.period) else a.period
        files["config.json"] = json.dumps(cfg, indent=1) + "\n"  # the starting config the agent and grader get
    period = float(cfg["CLOCK_PERIOD"])
    ref = sdc.base_sdc(cfg, f"{name} ({top})")
    if a.oracle_overrides:  # a config found by random search (search-limited designs)
        ov = json.load(open(a.oracle_overrides))
        ov = ov.get("overrides", ov)
        oracle_cfg = {**cfg, **ov}
        oracle_label = f"the random-search config `{a.oracle}`"
        oracle_doc = (f"the random-search config **{a.oracle}** of the failure classification ("
                      + ", ".join(f"`{k}`={json.dumps(v)}" for k, v in ov.items()) + ")")
    else:
        oracle_cfg = recipes.apply(cfg, a.oracle)
        oracle_label = f"recipe {a.oracle}"
        oracle_doc = f"recipe **{a.oracle}** ({recipes.DOC[a.oracle]})"
    seed_gl = texts.hidden_seed()
    flow_cap = max(600, int(4 * a.oracle_flow_sec))
    agent_t = max(600, -(-int(8 * a.oracle_flow_sec) // 300) * 300)
    gl_run = {"cycles": 4000, "seed": seed_gl, "reset_every": 0}
    spec = {
        "task": name, "family": "closure", "cores": CORES, "flow_timeout_sec": flow_cap,
        "editable": ["config.json"], "editable_dirs": [],
        "config_rules": {"start": cfg, "path_keys": {}, "rtl_keys": []},
        "functional": {"kind": "none"},
        "gl": {"kind": "latency", "L": 0, "run": gl_run, "timeout_sec": 1200},
    }
    public = {k: v for k, v in spec.items() if k != "gl"}
    public.update({"gl": {"kind": "latency", "L": 0, "public_run": {"cycles": 2000, "seed": 1, "reset_every": 0}},
                   "public_ref_sdc": "/opt/task/reference.sdc"})
    controls = {}
    sols = {"oracle": {"config.json": json.dumps(oracle_cfg, indent=1) + "\n"}}
    for c in a.controls:
        sols[c.lower()] = {"config.json": json.dumps(recipes.apply(cfg, c), indent=1) + "\n"}
        controls[c.lower()] = {"what": f"recipe {c}: {recipes.DOC[c]}", "expected": 0}
    fail_note = a.fail_note or "the starting config fails signoff"
    instruction = f"""# Close signoff on a Tiny Tapeout tile: `{top}`

You are the physical-design engineer hardening a Tiny Tapeout user design (one 1x1 tile, SKY130A,
`sky130_fd_sc_hd`) with LibreLane 3.0.17. The RTL is final and verified. With the starting configuration in
`/work/config.json` the flow runs to the end, but the layout does not pass signoff. Make it pass by changing the
flow configuration only.

## The design
- Top module `{top}`, sources in `/work/src` (read-only for grading: the grader uses its own copy of the RTL).
- One clock, `{cfg["CLOCK_PORT"]}`, period {period} ns. Constraints are LibreLane's standard ones (inputs and
  outputs delayed by 20% of the period, max transition 0.75 ns, max capacitance 0.2 pF, ±5% derate, 0.25 ns
  clock uncertainty). The exact file the grader uses is `/opt/task/reference.sdc`; the flow applies the same
  constraints when no SDC file is configured.
- Die area, pin template (`tt_def/`), power grid and routing layers are fixed by the tile.

## What you may change
Only `/work/config.json`. {texts.RULES_TEXT.format(extra="")}

## How you are graded
The grader copies your `config.json` into a fresh copy of the design, runs the full flow with the same image and
{CORES} cores, and scores 1 only if all of these hold, otherwise 0:
- the flow finishes; routing DRC, Magic DRC, LVS and antenna checks report 0 violations;
- static timing of the final layout (extracted parasitics, all 9 corners, `/opt/task/reference.sdc`) has setup
  and hold slack ≥ 0, no max-transition or max-capacitance violations, and no unclocked or unconstrained
  endpoints;
- the final gate-level netlist behaves exactly like the RTL, cycle for cycle, in a random simulation.

## Tools
- `flow [TAG]` runs LibreLane on `/work/config.json` into `/work/runs/TAG` (default `latest`, about
  {int(round(a.oracle_flow_sec, -1))} s), then prints `check`.
- `check [TAG]` checks the config rules, summarises the run's own reports, and re-times it exactly as the
  grader does.
- `gltest [TAG]` runs the gate-level simulation check on the run's final netlist.
"""
    rubric = [("config_ok", "`config.json` follows the rules (only flow-tuning keys changed, no file paths)")] + \
        texts.RUBRIC_PHYS + texts.RUBRIC_STA + \
        [("gl_tests", "the final gate-level netlist (sky130 functional cell models, unit delays) matches the original RTL on every cycle of a 4,000-cycle random simulation (hidden seed): every output bit the original drives to 0/1 must match; bits the original leaves X are don't-care")]
    return {
        "name": name, "family": "closure", "title": f"{name}: close signoff on `{top}` by flow configuration",
        "description": f"Make the Tiny Tapeout tile {top} pass SKY130 signoff by changing LibreLane flow-tuning settings only.",
        "keywords": ["sky130", "librelane", "signoff", "closure", "tinytapeout"],
        "workspace": files, "public_files": {"reference.sdc": ref}, "ref_sdc": ref,
        "spec": spec, "public_spec": public, "solutions": sols,
        "instruction": instruction, "rubric": rubric, "controls": controls,
        "agent_timeout_sec": agent_t, "verifier_timeout_sec": max(1800, flow_cap + 900),  # the flow, then STA and GL sim
        "timeout_reason": f"max(10 min, 8 × the oracle's {a.oracle_flow_sec:.0f} s flow), rounded up to 5 min",
        "metadata": {"family": "closure", "difficulty": "medium", "source_design": top,
                     "source_repo": url or "", "source_commit": sha or "", "license": lic,
                     "oracle": oracle_label, "expected_rewards": {"oracle": 1.0, "nop": 0.0, **{k: 0.0 for k in controls}}},
        "generator_cmd": a.cmd,
        "tools_doc": "`flow [TAG]`, `check [TAG]` (rules + the run's reports + reference STA), `gltest [TAG]` (gate-level equivalence of the run's netlist).",
        "objective": f"""The agent gets a Tiny Tapeout tile, `{top}` ("{tt.title(a.design)}"), whose RTL, constraints and tile
are fixed, and a LibreLane configuration with which {fail_note}. It must find flow settings that make the layout
pass every signoff check. {a.origin_note or ('This is the "' + a.cls + '" class of the failure classification' + chr(10) + '(`research/task_gen/README.md` §1): the design is feasible at its clock, and ' + ("a known recipe fixes it" if a.cls == "tool-limited" else "no fixed recipe fixes it but a configuration found by random search does") + ', so the')}
task tests whether the agent can read the flow's reports, identify the failing check and the flow step that
causes it, and pick the right knobs, rather than whether it can change the design.""",
        "provenance": f"""- Design: Tiny Tapeout project `{top}`, {url} at commit `{sha}` ({lic}, `LICENSE` and
  `info.yaml` are kept in the workspace). Prepared with `research/task_supply/prep_tt_projects.py`, which writes the
  LibreLane config TT's own hardening uses (project `src/config.json` + tile die area, pin DEF template, power
  pins, `RT_MAX_LAYER met4`).
{a.provenance_note or ("- Classification: `research/task_gen/data/classify/cls_final.csv` (class *" + a.cls + "*; recipes that pass:" + chr(10) + "  " + (a.passing_recipes or "none") + ").")}
- Reference SDC: `families/sdc.py` writes LibreLane 3.0.17's `base.sdc` with this design's values.""",
        "tree_notes": """- `environment/workspace/` is the agent's `/work` at the start; `tests/hidden/design/` is an identical pristine copy
  the grader rebuilds from. `environment/tools/` becomes `/opt/task` (helper commands, grader library, public
  `task.json`, `reference.sdc`).
- `tests/spec.json` is the grader's configuration: editable files, config rules (with the starting config), flow
  cap, gate-level check settings including the hidden seed.""",
        "verify_steps": f"""1. copies `tests/hidden/design` to `/grade/design` and overlays only `config.json` from the submission;
2. checks the config rules (`grader/rules.py`); a violation ends grading with reward 0;
3. runs `librelane ... --run-tag grade config.json` as user `flow` with `_OPENLANE_MAX_CORES={CORES}` and a
   {flow_cap // 60}-minute cap;
4. reads routing DRC, Magic DRC, LVS and antenna counts from `runs/grade/final/metrics.json`;
5. re-times `final/nl` + `final/spef/{{nom,min,max}}` with `tests/hidden/ref.sdc` (= the public
   `reference.sdc`) at all 9 corners (`grader/ref_sta.py`);
6. simulates the final netlist (`final/nl/{top}.nl.v`, sky130 functional models, unit delays) against the
   original RTL for 4,000 cycles of random inputs and checks every output bit on every cycle where the
   original drives 0/1 (`grader/latency.py`, latency 0; bits the original leaves X are don't-care, and their
   count is reported as `gl_ref_x_bits`).""",
        "oracle_doc": f"""The oracle is {oracle_doc} applied to the starting config:
`solution/oracle/config.json`. {a.oracle_note or ("It was found by the failure classification, which ran the default config, four" + chr(10) + "density perturbations, recipes R1/R3/R4/R5 and random configs on this design.")} Controls show that the task is not
solved by any change: the starting config and the listed recipes fail.""",
        "oracle_what": f"starting config + {oracle_label}",
        "limitations": """- The gate-level check is random simulation (4,000 cycles, one hidden seed), not formal equivalence.
- KLayout DRC is off, as in Tiny Tapeout's own hardening config (`RUN_KLAYOUT_DRC: 0`); Magic DRC is the DRC item.
- Fanout violations are reported but not graded (Tiny Tapeout does not gate on them).""",
    }
