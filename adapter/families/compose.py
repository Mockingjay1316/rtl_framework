"""Family "compose": two Tiny Tapeout blocks on unrelated clocks, joined by an async FIFO, hardened as one macro
(research/task_gen/compose). The starting config uses LibreLane's single-clock base.sdc, so the second clock is
never constrained. The agent writes the constraints from the written specification (and may tune the flow);
the grader re-times the layout with a hidden two-clock reference SDC and runs both blocks' and the FIFO's
cocotb tests on the final netlist. Oracle: the reference SDC as the flow's SDC + a recipe."""
import json, os, subprocess
from . import recipes, texts, tt
from .common import CORES

SKIP = {"results.xml", "make_rtl.log", "make_gl.log"}


def build(a):
    inst = a.instance
    meta = json.load(open(os.path.join(inst, "meta.json")))
    la, lb = tt.require_license(a.comp_a), tt.require_license(a.comp_b)
    lic_kind = la if la == lb else f"{la} (A), {lb} (B)"
    lic_text = f"{la} for both" if la == lb else f"{la} for A and {lb} for B"
    cfg = json.load(open(os.path.join(inst, "config.json")))
    top = cfg["DESIGN_NAME"]
    files = {"config.json": json.dumps(cfg, indent=1) + "\n"}
    # test/a and test/b are copies of each component's test/. Files there that the component's checkout does
    # not track are outputs of earlier test runs (cfib_demo: three 2.4 MB frame dumps); they are left out.
    stale = set()
    for side, comp in (("a", a.comp_a), ("b", a.comp_b)):
        if os.path.isdir(os.path.join(comp, ".git")):
            out = subprocess.run(["git", "-C", comp, "ls-files", "--others", "test"], capture_output=True,
                                 text=True, check=True).stdout.split()
            stale |= {os.path.join("test", side, os.path.relpath(f, "test")) for f in out}
    for sub in ("src", "test"):
        for root, dirs, fs in os.walk(os.path.join(inst, sub)):
            # build outputs, and virtualenvs some TT repos commit under test/ (rvce_uart_crc_cmd: 2,186 files)
            dirs[:] = [d for d in dirs if d not in ("__pycache__", "sim_build", "venv", ".venv", ".git")]
            for f in fs:
                if f in SKIP or f.endswith((".vcd", ".fst", ".pyc")):
                    continue
                p = os.path.join(root, f)
                if os.path.relpath(p, inst) not in stale:
                    files[os.path.relpath(p, inst)] = ("copy", p)
    for side, comp in (("a", a.comp_a), ("b", a.comp_b)):
        lic = os.path.join(comp, "LICENSE")
        if os.path.exists(lic):
            files[f"licenses/{side}_{os.path.basename(comp)}.LICENSE"] = ("copy", lic)
    ref = open(os.path.join(inst, "ref", "ref.sdc")).read()
    name = a.name or f"compose-{meta['a_top'].replace('tt_um_', '').lower()}-{meta['b_top'].replace('tt_um_', '').lower()}"
    flow_cap = max(600, int(4 * a.oracle_flow_sec))
    sdc_keys = {"PNR_SDC_FILE": ["dir::constraints.sdc"], "SIGNOFF_SDC_FILE": ["dir::constraints.sdc"]}
    spec = {
        "task": name, "family": "compose", "cores": CORES, "flow_timeout_sec": flow_cap,
        "editable": ["config.json", "constraints.sdc"], "editable_dirs": [],
        "config_rules": {"start": cfg, "path_keys": sdc_keys, "rtl_keys": []},
        "functional": {"kind": "none"},
        "gl": {"kind": "cocotb", "tests": ["test/a", "test/b", "test/fifo"], "timeout_sec": 1500},
    }
    public = dict(spec)
    sdc_cfg = {"PNR_SDC_FILE": "dir::constraints.sdc", "SIGNOFF_SDC_FILE": "dir::constraints.sdc"}
    oracle_sdc = ("# Oracle constraints: identical to the verifier's reference SDC (tests/hidden/ref.sdc).\n" + ref)
    sols = {"oracle": {"config.json": json.dumps({**recipes.apply(cfg, a.oracle), **sdc_cfg}, indent=1) + "\n",
                       "constraints.sdc": oracle_sdc}}
    controls = {}
    for c in a.controls:
        sols[f"trap_{c.lower()}"] = {"config.json": json.dumps(recipes.apply(cfg, c), indent=1) + "\n"}
        controls[f"trap_{c.lower()}"] = {"what": f"recipe {c} ({recipes.DOC[c]}), no SDC file (single-clock base.sdc)", "expected": 0}
    pa, pb = meta["pa"], meta["pb"]
    spec_text = meta["spec"]
    instruction = f"""# Constrain and close a two-clock integration macro: `{top}`

You are hardening an integration macro (SKY130A, `sky130_fd_sc_hd`, LibreLane 3.0.17) that combines two existing
Tiny Tapeout blocks with an asynchronous FIFO between them. The RTL is final and verified (each block's own
cocotb test and a FIFO test pass in `/work/test`). The starting `/work/config.json` has no SDC file, so the flow
uses LibreLane's single-clock default constraints.

Deliver constraints and a flow configuration with which the macro passes signoff **against its specification**.

## Specification
{spec_text}

Everything not stated follows the Tiny Tapeout / LibreLane defaults: 0.25 ns clock uncertainty and 0.15 ns clock
transition on every clock, propagated clocks, ±5% timing derate (early 0.95, late 1.05), max fanout 10, max
transition 0.75 ns, max capacitance 0.2 pF, inputs driven by `sky130_fd_sc_hd__inv_2` (pin `Y`), and a 33.442 fF
load on every output. `clk_a` and `clk_b` are the clock input ports; `rst_a_n` / `rst_b_n` are ordinary inputs of
their domains.

## What you may change
- `/work/constraints.sdc` (create it) and point `PNR_SDC_FILE` and `SIGNOFF_SDC_FILE` in `config.json` at it
  with the value `"dir::constraints.sdc"` (no other SDC file or path is accepted). {texts.SDC_RULES_TEXT}
- Flow-tuning keys in `/work/config.json`. {texts.RULES_TEXT.format(extra=" (other than the two SDC keys)")}
- The RTL, tests, die area and pins are fixed: the grader uses its own copies.

## How you are graded
The grader copies your `config.json` and `constraints.sdc` into a fresh copy of the design, runs the full flow
with the same image and {CORES} cores, and scores 1 only if all of these hold, otherwise 0:
- the flow finishes; routing DRC, Magic DRC, LVS and antenna checks report 0 violations;
- static timing of the final layout (extracted parasitics, all 9 corners) **with the grader's own reference
  constraints, written from the specification above**, has setup and hold slack ≥ 0, no max-transition or
  max-capacitance violations, and no unclocked or unconstrained endpoints. Your SDC drives the flow's
  optimisation; it is not used for grading;
- the block A, block B and FIFO cocotb tests pass on the final gate-level netlist.

## Tools
- `flow [TAG]` runs LibreLane on `/work/config.json` into `/work/runs/TAG` (default `latest`, about
  {int(round(a.oracle_flow_sec, -1))} s), then prints `check`.
- `check [TAG]` checks the config and SDC rules and summarises the run's own reports (with your constraints).
- `gltest [TAG]` runs the three cocotb tests on the run's final powered netlist (a few minutes).
- RTL tests: `cd /work/test/a && PATH=/opt/cocotb19/bin:$PATH make` (likewise `b`, `fifo`).
"""
    rubric = [("config_ok", "`config.json` follows the rules (flow-tuning keys; SDC keys only `dir::constraints.sdc`) and `constraints.sdc` uses only allowed commands")] + \
        texts.RUBRIC_PHYS + [(k, v.replace("reference SDC", "hidden two-clock reference SDC `tests/hidden/ref.sdc`")) for k, v in texts.RUBRIC_STA] + \
        [("gl_tests", "block A's, block B's and the FIFO's cocotb tests (`test/a`, `test/b`, `test/fifo`) pass on the final powered netlist (Icarus, sky130 functional models, unit delays)")]
    return {
        "name": name, "family": "compose",
        "title": f"{name}: constrain and close the two-clock macro `{top}`",
        "description": f"Write the SDC for a two-clock macro ({meta['a_top']} + {meta['b_top']} + async FIFO) from its specification and make it pass SKY130 signoff.",
        "keywords": ["sky130", "librelane", "signoff", "sdc", "multi-clock", "cdc", "composition"],
        "workspace": files, "public_files": {}, "ref_sdc": ref,
        "spec": spec, "public_spec": public, "solutions": sols,
        "instruction": instruction, "rubric": rubric, "controls": controls,
        "agent_timeout_sec": max(600, -(-int(8 * a.oracle_flow_sec) // 300) * 300), "verifier_timeout_sec": 2400,
        "timeout_reason": f"max(10 min, 8 × the oracle's {a.oracle_flow_sec:.0f} s flow), rounded up to 5 min",
        "metadata": {"family": "compose", "difficulty": "medium", "block_a": meta["a"], "block_b": meta["b"],
                     "clock_a_ns": pa, "clock_b_ns": pb, "license": lic_kind,
                     "oracle": f"reference SDC + recipe {a.oracle}",
                     "expected_rewards": {"oracle": 1.0, "nop": 0.0, **{k: 0.0 for k in controls}}},
        "generator_cmd": a.cmd,
        "tools_doc": "`flow [TAG]`, `check [TAG]` (rules + the run's own reports), `gltest [TAG]` (the three cocotb tests on the run's netlist).",
        "objective": f"""A composed task (`research/task_gen/README.md` §2): block A `{meta['a_top']}` (clock `clk_a`, {pa:g} ns)
and block B `{meta['b_top']}` (clock `clk_b`, {pb:g} ns) are joined by a Gray-pointer async FIFO into one macro.
The starting config uses the single-clock default SDC, so `clk_b`'s registers are unclocked and the flow neither
builds a proper clock tree target nor repairs hold for them, yet a generic fix ({", ".join(a.controls)}) makes
the flow's own signoff pass. The agent has to notice that its own reports are not trustworthy, write the
two-clock constraints the specification implies (clocks, asynchronous clock groups, per-domain I/O delays), and
then close the layout under them. Grading against a hidden reference SDC means a "pass" obtained with wrong
constraints scores 0.""",
        "provenance": f"""- Block A: {meta['a']}; block B: {meta['b']} (Tiny Tapeout projects; licenses {lic_text}, the license
  files are in `workspace/licenses/`). Repositories and commits: `research/task_supply/data/tt_sky130_projects_full.csv`.
- Composed with `research/task_gen/compose/compose.py` (prefixes each block's ports `a_*` / `b_*`, adds
  `cx_async_fifo.v` and `cx_top.v`, rewires each block's own testbench to the macro, writes `ref/ref.sdc` from the
  per-pin domain map); {a.data_note}.
- Testbench change: the gate-level power pins are tied through wires (`gl_power_wires` in compose.py), because
  iverilog will not connect a constant to the powered netlist's inout `VPWR`/`VGND`.""",
        "tree_notes": """- `environment/workspace/` is the agent's `/work` at the start (no `constraints.sdc` yet); `tests/hidden/design/` is
  an identical pristine copy the grader rebuilds from. `environment/tools/` becomes `/opt/task`.
- `tests/hidden/ref.sdc` is the reference SDC (hidden from the agent).""",
        "verify_steps": f"""1. copies `tests/hidden/design` to `/grade/design` and overlays only `config.json` and `constraints.sdc`;
2. checks the config rules and parses `constraints.sdc` against the SDC command allowlist (`grader/rules.py`);
   a violation ends grading with reward 0;
3. runs `librelane ... --run-tag grade config.json` as user `flow`, {CORES} cores, {flow_cap // 60}-minute cap;
4. reads routing DRC, Magic DRC, LVS and antenna counts from `final/metrics.json`;
5. re-times `final/nl` + `final/spef` with the hidden `tests/hidden/ref.sdc` at 9 corners (`grader/ref_sta.py`);
6. copies the pristine sources and tests, drops the final powered netlist in as `gate_level_netlist.v` and runs
   `make SIM=icarus GATES=yes` in `test/a`, `test/b`, `test/fifo` (cocotb 1.9) as user `flow`.""",
        "oracle_doc": f"""The oracle uses the reference SDC itself as `constraints.sdc` (with `PNR_SDC_FILE`/`SIGNOFF_SDC_FILE` pointing at
it) plus recipe **{a.oracle}** ({recipes.DOC[a.oracle]}).{(" " + a.oracle_note) if a.oracle_note else ""} The trap control applies the same kind of generic
recipe without any SDC: the flow's own signoff passes, but `clk_b` is unconstrained, and the reference STA finds
hold violations of several ns.""",
        "oracle_what": f"reference SDC as `constraints.sdc` + recipe {a.oracle}",
        "limitations": """- The reference SDC does not bound the FIFO's Gray-pointer crossings (`set_max_delay -datapath_only`); the
  asynchronous clock groups exclude them from timing. A stricter variant could add that.
- Gate-level tests use unit delays: they check the netlist's function, not its timing.
- KLayout DRC is off, as in Tiny Tapeout's hardening config; fanout violations are not graded.""",
    }
