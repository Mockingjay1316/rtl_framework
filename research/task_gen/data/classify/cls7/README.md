# Classification round 7 (cls7)

Rounds 3-6 (`../cls3/` to `../cls6/`) took one design per repo from every repo not prepared before. Round 7 takes
what is left: designs whose repo was prepared before but has not given a closure task, and classifies them the same
way.

**Draw (`draw.json`, `set.txt`).** From `research/task_supply/data/tt_sky130_projects_full.csv`, with the base filter
of the earlier rounds (Verilog or SystemVerilog, 9 corners, accessible, a license), the designs not prepared in rounds
1-6. Round 6 left out large designs (over 8,000 cells) that TT's metrics mark clean, but the base filter has only one,
and it was prepared in an earlier round.
23 more are left out because their repo has given a closure task (the README of every `closure-*` task names its
repo). Of the other 143, 38 share a repo with an earlier pick (`random.Random(20261222)` order, one design per repo);
105 are drawn: 52 small that TT's metrics mark as failing, 45 small clean, 8 large.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` into `tt_prep_r7`: 104 of 105 prepared (ttcad25a's
faramire_rotary_ring_wrapper has no `src/config.json`, as tt08's had in round 6).

**Same RTL as before (`samerepo.json`).** Each of the 104 was compared with every design prepared before from its repo,
by `classify/dup_check.py`'s content hash (RTL files outside `test/`, comments, whitespace and `tt_um_*` names
ignored). 92 have the same RTL as one of them, so their flows would repeat a verdict already reached; only the 12
whose RTL differs go on (8 small failing, 2 small clean, 2 large).

**Stages (`cls7_run.sh`).** Stage A (the default flow at each design's TT clock), then stage B (R1, R4, D4R4 where the
default finishes but fails signoff; `round2.py stageb`) and stage C (the other recipes and the density perturbations
where a stage-B recipe passes; `round2.py stagec`), in turn, on CPUs 4-7 and 8-11 with a 60-minute cap.
`cls7_snapshot.sh` copies the flow records and plans here (`stage*_flows.jsonl`, `stage*_plan.json`).

**Checks before a task is made** are round 4's (`../cls4/README.md`).

**Stage A (done).** Of the 12 default flows (`stageA_flows.jsonl`):
- 3 finish and fail signoff, and go to stage B: rebeccargb_styler (172 slew-violating pins), rejunity_lgn_mnist (100 ns;
  2,672 pins, 3 antenna nets) and rejunity_z80 (setup -4.95 ns, 2,361 pins).
- 1 finishes but has unclocked registers, so it is left out as in earlier rounds: rebeccargb_colorbars.
- 3 place hard macros, and the flow stops when it loads the config: their configs name the macro files relative to
  `src/` (`dir::../art/...`, `dir::../regfile_macro/...`), which the prep does not rewrite when it moves the config up a
  level, and tt09ball_gdsart's GDS is not in its repo at all (TT's build makes it with `art/make_gds.py`):
  rebeccargb_tt09ball_gdsart, krisjdev_artwork, kianv_rv32_regfile. They are left out: the task format has no hard
  macros (its gate-level check would need a model of each).
- 2 overfill the core at global placement (utilization 103% and 105%): rejunity_vga_test01,
  rebeccargb_vga_timing_experiments.
- 2 stop in detailed placement: rebeccargb_intercal_alu (in post-GPL repair) and toivoh_demo (in CTS).
- 1 reaches the 60-minute cap: rebeccargb_tt09ball_screensaver.

**Stage B (done, `stageB_flows.jsonl`).** rebeccargb_styler: D4R4 passes (R1 leaves 41 slew-violating pins, R4 misses
setup by 0.85 ns). rejunity_lgn_mnist: R1 finishes with 3,271 slew-violating pins; R4 and D4R4 reach the 60-minute cap.
rejunity_z80: R1 misses setup by 5.00 ns with 3,257 pins and D4R4 by 2.77 ns with 331; R4 reaches the cap. So only
styler goes to stage C.

**Stage C (done, `stageC_flows.jsonl`).** On styler only D4R4 passes: R4 and R7 fix every slew violation but miss
setup by 0.85 and 0.50 ns, R3 and R5 miss setup and leave 14 and 15 violations, R6, D4R1, SD4 and R1 leave 11-41, and
the density perturbations 128-199. `cls7_run.sh` wrote `CLS7_DONE` at 21:49 on 2026-12-21.

## Tasks

| task | TT metrics | clock | oracle | passing recipes | what the default leaves |
|---|---|---|---|---|---|
| closure-rebeccargb_styler | slew | 20 ns | D4R4 | D4R4 | slew (17 nets), setup met by only 1.02 ns; every AREA 0 recipe that fixes the slew misses setup |

Round 7 gives 1 task (`adapter/build_batch11.sh`); no stage-C design is left out.
