# Pipelining search over sequential TT designs (records)

Made by `research/task_gen/pipeline/pipe_search.py`, in the work dir `pipe3`. Section 3 of
`research/task_gen/README.md` has the narrative.

| File | What |
|---|---|
| `seq_designs.txt` | the 70 candidate designs (TT project dirs); 68 prepared |
| `seq_periods.json` | per-design clock grid (0.45 / 0.6 / 0.75 × estimated critical path), `bound --period-map` |
| `bound.jsonl` | zero-wire synthesis bounds: variant × period × strategy (DELAY 0, DELAY 4) |
| `plan.json` | round-1 pick (9 designs; `pick --margin 0.75`) |
| `plan_pick2_all.json`, `plan_r3.json` | the pick after ret3 / iret3 were bounded, and its 2 new designs |
| `equiv.jsonl` | latency check of each picked variant against the original (`equiv`) |
| `dropped.tsv` | picked designs that were dropped, and why |
| `flows.jsonl`, `report.md` | real flows (variant × recipe at the picked clock) and the summary table |
| `round3.sh`, `round6.sh`, `period_map_r3.json`, `period_map_r6.json` | later rounds (looser clocks, L = 3 variants) |
| `plan_pick6_all.json` | the pick after round 6 |
| `period_map_all.json` | every clock bounded per design, for the AREA 0 bounds of the originals |
| `closure_cands.json`, `clos1_plan.json`, `clos1_flows.jsonl` | first closure attempt: each design's feasibility edge on the grid (no task) |
| `tighten_map.json`, `tighten_plan.json`, `tighten_plan.log` | closure at a tightened clock: clocks bounded per design, and the 6 picked (`pipeline/tighten.py`) |
| `clos2_*` | real flows of the 6 picks: starting config, R1, R4, R5, SD0, SD4 (`pipe_search.py flows --recipes def,R1,R4,SD0,SD4,R5`) |
| `clos3_*` | the 4 picks that came closest, with R1/R4/R7 under DELAY 0 / DELAY 4 synthesis (`clos3_run.sh`) |
