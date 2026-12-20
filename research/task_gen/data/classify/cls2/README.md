# Classification round 2 (cls2)

The 300 designs prepared for the clock scan (`tt_prep_scan`) do not overlap the 39 of the first classification.
TT's own metrics mark 211 of them dirty. All 211 ran the default flow at their TT clock, and
`research/task_gen/classify/round2.py` stages the rest (see `research/task_gen/README.md` §1, "Classification
round 2").

| File | What |
|---|---|
| `stageA_flows.jsonl` | default flow of each design (`pipe_search.py flows --recipes def`): 105 designs locally (`cls2l`), 106 on amd64 (`cls2r`, `remote_cls2r.sh`), 30-minute cap per flow |
| `stageB_plan.json`, `stageB_flows.jsonl` | R1, R4, D4R4 on each design whose default flow completes but fails signoff, minus designs without a LICENSE file and designs with unclocked register pins (`round2.py stageb`, `cls2B_only_loop.sh`) |
| `stageC_plan.json`, `stageC_flows.jsonl` | R3, R5, SD4, D4R1, R6, R7 and four density perturbations of the starting config (n-2..n+2) on each design where a stage-B recipe passes (`round2.py stagec`, `cls2C_loop.sh`) |

Each `*_flows.jsonl` line is one flow's signoff metrics (`pipe_search.py collect`); the job name is
`<design>__orig__P<clock>__<recipe>`. Stage A ran on both machines while stages B and C ran locally (arm64). Stage
B used two pinned 4-CPU slots, and stage C two 4-thread slots floating over all CPUs.

Notes:
- 49 of the 300 configs set the deprecated OpenLane 1 variable `PL_TARGET_DENSITY` (a fraction). LibreLane
  translates it and lets it override `PL_TARGET_DENSITY_PCT`, so density perturbations must move the old
  variable. The first runs of n-2..n+2 on SkyKing and uart_mvm moved only the new one; they were identical to
  the default and were re-run (`pipe_search.py recipe()` handles both). The first classification's 39 designs
  do not use the old variable.
- comm_ic_bhavuk passes D4R4 in stage B with 45 unclocked register pins. Fixing that needs constraints, not flow
  settings, so it is not a closure task (the filter that skips such designs was added after it ran).

Tasks so far (`adapter/build_batch6.sh`): `closure-nicklausthompson_skyking`, `closure-uart_mvm`,
`closure-customalu`, all "tool-limited" (R4 passes; R1, R6, SD4 and the density perturbations fail).
