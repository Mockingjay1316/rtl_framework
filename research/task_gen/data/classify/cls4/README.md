# Classification round 4 (cls4)

The next batch from the same pool as round 3 (`../cls3/`), classified the same way.

**Draw (`draw.json`, `set.txt`).** Round 3's candidate list rebuilt with its own filter (TT table
`research/task_supply/data/tt_sky130_projects_full.csv`: Verilog or SystemVerilog, 9-corner metrics, repo reachable,
a license in the table, not prepared before round 3, at most 8,000 cells, dirty by TT's own metrics) gives the same
701 designs and, shuffled with `random.Random(20261220)`, the same first 240 as round 3's `draw.json`. Round 4 takes
the rest of that order (461 designs), drops the 84 whose repo (the table's `repo` column) was prepared already or
appeared earlier in the order (round 3 found such duplicates only at stage C, `../cls3/skip.txt`), and keeps the
first 240 of the 377 left.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` into `tt_prep_r4`: all 240 prepared. Their git
remotes match none of the 535 repos prepared before and none repeats within the round, so `skip.txt` is empty. The
work copies leave out committed virtualenvs (`.venv*`, one repo's has dangling links) besides what round 3 left out.

**Stage A (`stageA_plan_l.json`, `stageA_plan_m.json`, `cls4A.sh`).** The default flow at each design's TT clock,
30-minute cap, all local: 160 designs on two slots floating over all CPUs (`cls4l`) and 80, every third by cell
count, on CPUs 4-7 (`cls4m`). Stages B and C (`cls4B_loop.sh`, `cls4C_loop.sh`) follow as in round 3, each on one
floating slot, with overflow directories as composite chunks free their slots.
