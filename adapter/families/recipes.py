"""Flow recipes from the failure classification (research/task_gen/classify/make_jobs.py), used as oracles and
controls. Each is a dict of config.json overrides; all keys are flow-tuning keys allowed by grader/rules.py."""
ONEX = ["sky130_fd_sc_hd__buf_1", "sky130_fd_sc_hd__clkbuf_1",
        "sky130_fd_sc_hd__clkdlybuf4s25_1", "sky130_fd_sc_hd__clkdlybuf4s50_1"]
# R1 "repair harder": repair margins, post-GRT repair, antenna iterations, heuristic diodes
R1 = {"DESIGN_REPAIR_MAX_SLEW_PCT": 40, "DESIGN_REPAIR_MAX_CAP_PCT": 40,
      "GRT_DESIGN_REPAIR_MAX_SLEW_PCT": 40, "GRT_DESIGN_REPAIR_MAX_CAP_PCT": 40,
      "RUN_POST_GRT_DESIGN_REPAIR": True, "RUN_POST_GRT_RESIZER_TIMING": True,
      "GRT_ANTENNA_REPAIR_ITERS": 10, "DRT_ANTENNA_REPAIR_ITERS": 10, "RUN_HEURISTIC_DIODE_INSERTION": True}
# R3: R1 + exclude 1x buffers + max fanout 6
R3 = {**R1, "EXTRA_EXCLUDED_CELLS": ONEX, "MAX_FANOUT_CONSTRAINT": 6}
# R4 "repair last": nothing that adds load (post-GRT hold buffers, heuristic diodes) runs after the final slew/cap repair
R4 = {**R3, "RUN_POST_GRT_RESIZER_TIMING": False, "RUN_HEURISTIC_DIODE_INSERTION": False}
# R5 "timing push": R4 + delay-oriented synthesis and setup margins
R5 = {**R4, "SYNTH_STRATEGY": "DELAY 1", "PL_RESIZER_SETUP_SLACK_MARGIN": 0.2,
      "RUN_POST_GRT_RESIZER_TIMING": True, "GRT_RESIZER_SETUP_SLACK_MARGIN": 0.1,
      "GRT_RESIZER_HOLD_SLACK_MARGIN": 0.0}
# R6: R1 without heuristic diodes (keeps post-GRT resizer timing, unlike R4). Not in the classification ladder.
R6 = {**R1, "RUN_HEURISTIC_DIODE_INSERTION": False}
# R7: R3 without heuristic diodes (= R4 with post-GRT resizer timing on). Not in the classification ladder.
R7 = {**R3, "RUN_HEURISTIC_DIODE_INSERTION": False}
# SD0 / SD4: synthesis strategy only. Not in the classification ladder.
SD0 = {"SYNTH_STRATEGY": "DELAY 0"}
SD4 = {"SYNTH_STRATEGY": "DELAY 4"}
# D0R1 ... D4R7: R1 / R4 / R7 with SYNTH_STRATEGY "DELAY 0" or "DELAY 4". Not in the classification ladder.
D0R1, D4R1 = {**R1, **SD0}, {**R1, **SD4}
D0R4, D4R4 = {**R4, **SD0}, {**R4, **SD4}
D0R7, D4R7 = {**R7, **SD0}, {**R7, **SD4}
RECIPES = {"R1": R1, "R3": R3, "R4": R4, "R5": R5, "R6": R6, "R7": R7, "SD0": SD0, "SD4": SD4,
           "D0R1": D0R1, "D4R1": D4R1, "D0R4": D0R4, "D4R4": D4R4, "D0R7": D0R7, "D4R7": D4R7, "none": {}}
DOC = {
    "R1": "repair margins 40%, post-GRT design repair and resizer timing, 10 antenna repair iterations, heuristic diodes",
    "R3": "R1 + exclude 1x buffers (buf_1, clkbuf_1, clkdlybuf4s25_1/50_1) + MAX_FANOUT_CONSTRAINT 6",
    "R4": "R3 without post-GRT resizer timing and without heuristic diodes (nothing adds load after the last slew/cap repair)",
    "R5": "R4 + SYNTH_STRATEGY \"DELAY 1\", setup slack margins 0.2/0.1 ns, post-GRT resizer timing on, no extra hold margin",
    "R6": "R1 without heuristic diodes (post-GRT resizer timing stays on)",
    "R7": "R4 + post-GRT resizer timing on; the same as R3 without heuristic diodes",
    "SD0": "SYNTH_STRATEGY \"DELAY 0\" (delay-oriented synthesis), nothing else",
    "SD4": "SYNTH_STRATEGY \"DELAY 4\" (delay-oriented synthesis), nothing else",
    "D0R1": "R1 with SYNTH_STRATEGY \"DELAY 0\"",
    "D4R1": "R1 with SYNTH_STRATEGY \"DELAY 4\"",
    "D0R4": "R4 with SYNTH_STRATEGY \"DELAY 0\"",
    "D4R4": "R4 with SYNTH_STRATEGY \"DELAY 4\"",
    "D0R7": "R7 with SYNTH_STRATEGY \"DELAY 0\"",
    "D4R7": "R7 with SYNTH_STRATEGY \"DELAY 4\"",
    "none": "no flow change: the starting config as given",
}


def apply(cfg, name):
    return {**cfg, **RECIPES[name]} if name else dict(cfg)
