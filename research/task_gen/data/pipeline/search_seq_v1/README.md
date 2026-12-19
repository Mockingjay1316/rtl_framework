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
| `round3.sh` | the commands of round 3 |
| `closure_cands.json` | designs right at their feasibility edge (closure candidates at a tightened clock) |
