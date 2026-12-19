# Composite third round (v2) and fourth round (v3): pair draws

Both rounds draw from `pool_v2.txt` (the 70 components that passed stage 1 at least once) with
`compose/pairs.py`, leaving out five components:
- customalu (runaway OpenROAD);
- mcs4_cpu (slow gate-level tests);
- seven_segment_games and jjy_spi_watchdog (test timeouts);
- jakedrew_qei (testbench without the top module).

A pair already drawn in an earlier round, in either order, is skipped.

```
# v2: 65 pairs
python3 research/task_gen/compose/pairs.py --pool pool_v2.txt --seed 20261220 --offset 3 \
  --exclude-pairs pairs_v0.tsv pairs_v1.tsv pairs_smoke.tsv \
  --exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,jakedrew_qei --out pairs_v2.tsv
# v3
python3 research/task_gen/compose/pairs.py --pool pool_v2.txt --seed 20261221 --offset 7 \
  --exclude-pairs pairs_v0.tsv pairs_v1.tsv pairs_smoke.tsv pairs_v2.tsv \
  --exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,jakedrew_qei --out pairs_v3.tsv
```

`pairs_v0.tsv` is `../pairs_v0.tsv`, `pairs_v1.tsv` is `../v1/pairs_v1.tsv`. `pairs_smoke.tsv` is the 1-pair smoke
test of the composite pipeline. That pair is in `../pairs_v0.tsv` as well, so excluding it changes nothing.

Chunks: v2a and v2b are pairs 1–22 and 23–44 of `pairs_v2.tsv`, run locally (`local_compose.sh`); v2c is
pairs 45–65, run on amd64 (`remote_v2c.sh`). v3 (63 pairs) runs in three local chunks of 21: v3a, v3b, v3c.
