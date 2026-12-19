#!/usr/bin/env python3
"""Create the variant design dirs for failure classification.

For each design: 4 small "noise" perturbations of the default (placement density +-1, +-2 points),
a fixed recipe library (R1, R3, R4, R5), N random configs from the allowed surface (spec keys never
touched), and 4 synthesis-only bound runs (different SYNTH_STRATEGY, stopped after pre-layout STA).

usage: make_jobs.py <prepared designs dir> <out src dir> <n_random> <design> [design ...]
Writes <out>/<design>__<variant>/ dirs, <out>/variants.json (variant -> overrides) and
<out>/jobs_full.txt / jobs_bound.txt (one variant dir name per line, round-robin over designs).
"""
import hashlib, json, os, random, shutil, sys

SPEC_KEYS = {  # never changed by any variant: these define the task, not the solution
    "CLOCK_PERIOD", "CLOCK_PORT", "DIE_AREA", "FP_DEF_TEMPLATE", "MAX_TRANSITION_CONSTRAINT",
    "MAX_CAPACITANCE_CONSTRAINT", "IO_DELAY_CONSTRAINT", "CLOCK_UNCERTAINTY_CONSTRAINT",
    "TIME_DERATING_CONSTRAINT", "STA_CORNERS", "RT_MAX_LAYER", "VERILOG_FILES", "DESIGN_NAME",
}
ONEX = ["sky130_fd_sc_hd__buf_1", "sky130_fd_sc_hd__clkbuf_1",
        "sky130_fd_sc_hd__clkdlybuf4s25_1", "sky130_fd_sc_hd__clkdlybuf4s50_1"]
R1 = {"DESIGN_REPAIR_MAX_SLEW_PCT": 40, "DESIGN_REPAIR_MAX_CAP_PCT": 40,
      "GRT_DESIGN_REPAIR_MAX_SLEW_PCT": 40, "GRT_DESIGN_REPAIR_MAX_CAP_PCT": 40,
      "RUN_POST_GRT_DESIGN_REPAIR": True, "RUN_POST_GRT_RESIZER_TIMING": True,
      "GRT_ANTENNA_REPAIR_ITERS": 10, "DRT_ANTENNA_REPAIR_ITERS": 10, "RUN_HEURISTIC_DIODE_INSERTION": True}
R3 = {**R1, "EXTRA_EXCLUDED_CELLS": ONEX, "MAX_FANOUT_CONSTRAINT": 6}
# R4 "repair last": nothing that adds load (hold delay cells, heuristic diodes) runs after the
# final slew/cap repair (RepairDesignPostGRT is step 40; diodes 42 and post-GRT hold repair 44).
R4 = {**R3, "RUN_POST_GRT_RESIZER_TIMING": False, "RUN_HEURISTIC_DIODE_INSERTION": False}
# R5 "timing push": R4 plus delay-oriented synthesis and setup margins, post-GRT setup repair back on
# but with no extra hold margin.
R5 = {**R4, "SYNTH_STRATEGY": "DELAY 1", "PL_RESIZER_SETUP_SLACK_MARGIN": 0.2,
      "RUN_POST_GRT_RESIZER_TIMING": True, "GRT_RESIZER_SETUP_SLACK_MARGIN": 0.1,
      "GRT_RESIZER_HOLD_SLACK_MARGIN": 0.0}
RECIPES = {"R1": R1, "R3": R3, "R4": R4, "R5": R5}
# R6 (added 2026-12-19 for the pipelining search, not part of the classification ladder): R1 without heuristic
# diodes. Diodes on high-fanout nets left slew violations, and R4, which drops them, also turns off post-GRT
# resizer timing.
R6 = {**R1, "RUN_HEURISTIC_DIODE_INSERTION": False}
# R7: R3 without heuristic diodes (= R4 with post-GRT resizer timing on). R6 left a slew violation on a net that
# a 1x fanout buffer drives; R3 excludes 1x buffers.
R7 = {**R3, "RUN_HEURISTIC_DIODE_INSERTION": False}
# SD0 / SD4: synthesis strategy only (DELAY 0 / DELAY 4), for designs whose starting config (AREA 0 synthesis) is
# infeasible by the zero-wire bound while DELAY synthesis is not.
SD0 = {"SYNTH_STRATEGY": "DELAY 0"}
SD4 = {"SYNTH_STRATEGY": "DELAY 4"}
# D0R1 ... D4R7: a repair recipe with delay-oriented synthesis, for the same designs when DELAY synthesis has the
# setup room but leaves slew/cap violations
D0R1, D4R1 = {**R1, **SD0}, {**R1, **SD4}
D0R4, D4R4 = {**R4, **SD0}, {**R4, **SD4}
D0R7, D4R7 = {**R7, **SD0}, {**R7, **SD4}
EXTRA_RECIPES = {"R6": R6, "R7": R7, "SD0": SD0, "SD4": SD4, "D0R1": D0R1, "D4R1": D4R1, "D0R4": D0R4,
                 "D4R4": D4R4, "D0R7": D0R7, "D4R7": D4R7}
BOUND = {"bAREA0": "AREA 0", "bDELAY0": "DELAY 0", "bDELAY2": "DELAY 2", "bDELAY4": "DELAY 4"}


def random_cfg(rng, base_density):
    c = {
        "PL_TARGET_DENSITY_PCT": max(35, min(85, base_density + rng.randint(-15, 15))),
        "SYNTH_STRATEGY": rng.choice(["AREA 0", "AREA 1", "AREA 2", "AREA 3",
                                      "DELAY 0", "DELAY 1", "DELAY 2", "DELAY 3", "DELAY 4"]),
        "DESIGN_REPAIR_MAX_SLEW_PCT": rng.randint(10, 50),
        "DESIGN_REPAIR_MAX_CAP_PCT": rng.randint(10, 50),
        "GRT_DESIGN_REPAIR_MAX_SLEW_PCT": rng.randint(5, 40),
        "GRT_DESIGN_REPAIR_MAX_CAP_PCT": rng.randint(5, 40),
        "RUN_POST_GRT_DESIGN_REPAIR": rng.random() < 0.5,
        "RUN_POST_GRT_RESIZER_TIMING": rng.random() < 0.5,
        "PL_RESIZER_SETUP_SLACK_MARGIN": round(rng.uniform(0, 0.4), 3),
        "PL_RESIZER_HOLD_SLACK_MARGIN": round(rng.uniform(0, 0.3), 3),
        "GRT_RESIZER_SETUP_SLACK_MARGIN": round(rng.uniform(0, 0.3), 3),
        "GRT_RESIZER_HOLD_SLACK_MARGIN": round(rng.uniform(0, 0.2), 3),
        "MAX_FANOUT_CONSTRAINT": rng.randint(4, 12),
        "EXTRA_EXCLUDED_CELLS": rng.choice([[], ONEX[:1], ONEX]),
        "RUN_HEURISTIC_DIODE_INSERTION": rng.random() < 0.5,
        "GRT_ANTENNA_REPAIR_ITERS": rng.randint(3, 10),
        "CTS_SINK_CLUSTERING_SIZE": rng.randint(10, 30),
        "CTS_SINK_CLUSTERING_MAX_DIAMETER": rng.randint(30, 80),
        "GPL_CELL_PADDING": rng.randint(0, 2),
        "DPL_CELL_PADDING": rng.randint(0, 2),
    }
    return c


def main():
    prep, out, n_rand, designs = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4:]
    os.makedirs(out, exist_ok=True)
    variants, full, bound = {}, {d: [] for d in designs}, {d: [] for d in designs}
    for d in designs:
        cfg = json.load(open(os.path.join(prep, d, "config.json")))
        dens = int(cfg.get("PL_TARGET_DENSITY_PCT", 60))
        vs = {f"n{k:+d}": {"PL_TARGET_DENSITY_PCT": dens + k} for k in (-2, -1, 1, 2)}
        vs.update(RECIPES)
        rng = random.Random(int(hashlib.sha256(d.encode()).hexdigest()[:8], 16))
        for i in range(n_rand):
            vs[f"rand{i}"] = random_cfg(rng, dens)
        for name, ov in vs.items():
            assert not (set(ov) & SPEC_KEYS), (name, set(ov) & SPEC_KEYS)
            full[d].append((name, ov))
        for name, strat in BOUND.items():
            bound[d].append((name, {"SYNTH_STRATEGY": strat}))
        for name, ov in full[d] + bound[d]:
            v = f"{d}__{name}"
            dst = os.path.join(out, v)
            shutil.rmtree(dst, ignore_errors=True)
            shutil.copytree(os.path.join(prep, d), dst, ignore=shutil.ignore_patterns("runs", ".git"))
            c = dict(cfg); c.update(ov)
            json.dump(c, open(os.path.join(dst, "config.json"), "w"), indent=1)
            variants[v] = {"design": d, "variant": name, "overrides": ov}
    json.dump(variants, open(os.path.join(out, "variants.json"), "w"), indent=1)
    # round-robin order so early results cover every design
    for fname, table in (("jobs_full.txt", full), ("jobs_bound.txt", bound)):
        rows, i = [], 0
        while any(i < len(table[d]) for d in designs):
            rows += [f"{d}__{table[d][i][0]}" for d in designs if i < len(table[d])]
            i += 1
        open(os.path.join(out, fname), "w").write("\n".join(rows) + "\n")
    print(len(variants), "variant dirs;", sum(map(len, full.values())), "full jobs,",
          sum(map(len, bound.values())), "bound jobs")


if __name__ == "__main__":
    main()
