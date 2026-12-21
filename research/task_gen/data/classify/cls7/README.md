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
