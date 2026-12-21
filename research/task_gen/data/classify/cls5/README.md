# Classification round 5 (cls5)

The last batch from the same pool as rounds 3 and 4 (`../cls3/`, `../cls4/`), classified the same way.

**Draw (`draw.json`, `set.txt`).** Round 4's draw rebuilt (same filter, `random.Random(20261220)`, repo
deduplication) reproduces round 3's first 240 and round 4's 240 exactly; of the 377 distinct-repo designs after
round 3, round 5 takes the 137 that round 4 left.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` into `tt_prep_r5`: 134 of 137 prepared (tt07's
28add11_QOAdecode and calonso88_74181 have no `src/config.json`; ttsky25b's sleepy_module's layout does not parse).
Their git remotes match none of the 775 repos prepared before and none repeats within the round.

**Stage A (`stageA_plan_l.json`, `stageA_plan_m.json`, `cls5A.sh`).** The default flow at each design's TT clock,
30-minute cap: 89 designs on CPUs 8-11 and 12-15 (`cls5l`) and 45, every third by cell count, on CPUs 4-7
(`cls5m`). Stages B and C (`cls5B_loop.sh`, `cls5C_loop.sh`) follow as in round 4, each on one floating slot.

**Checks before a task is made** are round 4's (`../cls4/README.md`).

## Tasks

`adapter/build_batch9.sh`.

| task | clock | oracle | passing recipes | failure |
|---|---|---|---|---|

## Not added

| design | why |
|---|---|
| tt09 Nishanth_RISCV (Nishanth2969/TT_RISCV) | a copy: KoushikCSN_RISCV's 14 RTL files but for the top module's name (`closure-koushikcsn_riscv`, round 4), with the same failure (`classify/dup_check.py`) |
