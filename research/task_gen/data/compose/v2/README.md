# Composite third (v2), fourth (v3) and fifth (v4) rounds: pair draws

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
# v4: 54 pairs; also leaves out the components that fail every time or cannot be redistributed:
#   preethi8a_adaptive_lfsr_prng (fails gate-level tests), approximate_mac (no LICENSE),
#   gmejiamtz, arminkardovic_montenegro_securekey, harshilkundety_ro_trng (composed RTL tests fail 6/6 each)
python3 research/task_gen/compose/pairs.py --pool pool_v2.txt --seed 20261222 --offset 11 \
  --exclude-pairs pairs_v0.tsv pairs_v1.tsv pairs_smoke.tsv pairs_v2.tsv pairs_v3.tsv \
  --exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,preethi8a_adaptive_lfsr_prng,approximate_mac,gmejiamtz,arminkardovic_montenegro_securekey,harshilkundety_ro_trng \
  --out pairs_v4.tsv
# v5: 54 pairs, same pool and exclusions as v4
python3 research/task_gen/compose/pairs.py --pool pool_v2.txt --seed 20261223 --offset 13 \
  --exclude-pairs pairs_v0.tsv pairs_v1.tsv pairs_smoke.tsv pairs_v2.tsv pairs_v3.tsv pairs_v4.tsv \
  --exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,preethi8a_adaptive_lfsr_prng,approximate_mac,gmejiamtz,arminkardovic_montenegro_securekey,harshilkundety_ro_trng \
  --out pairs_v5.tsv
# v6: 53 pairs, same pool and exclusions
python3 research/task_gen/compose/pairs.py --pool pool_v2.txt --seed 20261224 --offset 17 \
  --exclude-pairs pairs_v0.tsv pairs_v1.tsv pairs_smoke.tsv pairs_v2.tsv pairs_v3.tsv pairs_v4.tsv pairs_v5.tsv \
  --exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,preethi8a_adaptive_lfsr_prng,approximate_mac,gmejiamtz,arminkardovic_montenegro_securekey,harshilkundety_ro_trng \
  --out pairs_v6.tsv
```

The v2 and v3 commands also list `jakedrew_qei`; it is not in `pool_v2.txt`, so that exclusion has no effect.

`pairs_v0.tsv` is `../pairs_v0.tsv`, `pairs_v1.tsv` is `../v1/pairs_v1.tsv`. `pairs_smoke.tsv` is the 1-pair smoke
test of the composite pipeline. That pair is in `../pairs_v0.tsv` as well, so excluding it changes nothing.

Chunks: v2a and v2b are pairs 1–22 and 23–44 of `pairs_v2.tsv`, run locally (`local_compose.sh`); v2c is
pairs 45–65, run on amd64 (`remote_v2c.sh`). v3 (63 pairs) runs in three local chunks of 21: v3a, v3b, v3c. v4 (54 pairs) runs in three local chunks of 18: v4a (pairs 1–18, CPUs 0-3), v4b (19–36, 4-7), v4c
(37–54, 16-19, later moved to 4-7 after v4b); `queue_v4.sh` starts each when the run before it on those CPUs is
done. v5 (54 pairs) runs the same way: v5a on 16-19, v5b on 0-3, v5c on 4-7 (`queue_v5.sh`). `pairs_v5a_fix.tsv` is v5a's
rongbin99_happyredmapleleaf + rte_sine_synth, rerun alone after the `compose.py` include-clash fix
(`local_compose.sh pairs_v5a_fix.tsv cx_v5a_fix 0-19 "0-19 0-19"`, then `local_rx.sh R7`). v6 (53 pairs): v6a on amd64
CPUs 0-3 (`remote_v6a.sh`), v6b locally on 16-19 (`queue_v6.sh`), v6c on amd64 0-3 after v6a (`remote_v6c.sh`). v6a's dir was copied back for selection and task generation.
v7 (50 pairs, `pairs_v7.tsv`, seed 20261225, offset 19, same exclusions plus `pairs_v6.tsv`): v7a on 16-19, v7b on 0-3, v7c on
4-7 (`queue_v7.sh`). v6c's dir was copied back from amd64 like v6a's.
v8 (53 pairs, `pairs_v8.tsv`, seed 20261226, offset 23, same exclusions plus `pairs_v7.tsv`; command below): v8a locally on
0-3 after v7b, v8b locally on 16-19 with flows on 16-19 and 4-7 (`queue_v8.sh`), v8c on amd64 CPUs 4-7 (`remote_v8c.sh`).

    pairs.py --pool pool_v2.txt --seed 20261226 --offset 23 \
      --exclude-pairs ../pairs_v0.tsv ../v1/pairs_v1.tsv pairs_smoke.tsv pairs_v2.tsv pairs_v3.tsv pairs_v4.tsv \
        pairs_v5.tsv pairs_v6.tsv pairs_v7.tsv \
      --exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,preethi8a_adaptive_lfsr_prng,approximate_mac,gmejiamtz,arminkardovic_montenegro_securekey,harshilkundety_ro_trng \
      --out pairs_v8.tsv   # then split 1-18, 19-36, 37-53 into pairs_v8a/b/c.tsv

v9 (41 pairs, `pairs_v9.tsv`, seed 20261227, offset 29, the same command with `pairs_v8.tsv` added to
`--exclude-pairs`; split 1-14, 15-28, 29-41): v9a locally on 0-3 (`queue_v9.sh`), v9b and then v9c on amd64 CPUs 4-7
(`remote_v9.sh`). 41 of the 61 round-robin pairs pass the area and earlier-draw filters (53 in v8).
The amd64 host went offline during v9b; v9c ran locally on 0-3 instead (`queue_v9c_local.sh`, after R7 on v9a's
hold-only candidate).

v10 (44 pairs, `pairs_v10.tsv`, seed 20261228, offset 30, `pairs_v9.tsv` added to `--exclude-pairs`; split 1-15,
16-30, 31-44): v10a on 16-19 and v10b on 4-7, v10c on 0-3 (`queue_v10.sh`).

v11 (51 pairs, `pairs_v11.tsv`, seed 20261229, offset 31, `pairs_v10.tsv` added to `--exclude-pairs`; split 1-17,
18-34, 35-51): v11a on 4-7 after v10b, v11b on 0-3 after v10c, v11c on 16-19 after round 3's local stage-A rerun
(`queue_v11.sh`).

v12 (42 pairs, `pairs_v12.tsv`, seed 20261230, offset 32, `pairs_v11.tsv` added to `--exclude-pairs`; split 1-14,
15-28, 29-42): v12a on 4-7, v12b on floating cores after the local v9b rerun, v12c on 0-3 after v11b (`queue_v12.sh`).

v13 (45 pairs, `pairs_v13.tsv`, seed 20261231, offset 33, `pairs_v12.tsv` added to `--exclude-pairs`; split 1-23,
24-45): v13a on 8-11 and v13b on 12-15, once round 3's stage B is done there (`queue_v13.sh`).

v14 (31 pairs, `pairs_v14.tsv`, seed 20270101, offset 34, `pairs_v13.tsv` added to `--exclude-pairs`, and the first
draw with `--dedup-by macro`, which compares blocks by macro name so that a design taped out on two shuttles counts
once; split 1-16, 17-31): v14a on 12-15 after v13b, v14b on 0-3 after v12c (`queue_v14.sh`). With the default
(`component`) the same command reproduces `pairs_v13.tsv` for v13's arguments, and for v13's arguments `macro`
leaves out the two pairs `compose/dedup.py` dropped from v13a. From v12c on, each select file is filtered by
`compose/dedup.py` before generation (`select_<chunk>_dedup.tsv`).

v15 (34 pairs, `pairs_v15.tsv`, seed 20270102, offset 35, `pairs_v14.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-17, 18-34): v15a on 0-3 after v14b, v15b on 16-19 after round 4's stage-B twin `cls4B6`
(`queue_v15.sh`).

v16 (40 pairs, `pairs_v16.tsv`, seed 20270103, offset 36, `pairs_v15.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-20, 21-40): v16a on 16-19 after v15b, v16b on 0-3 after v15a (`queue_v16.sh`).

v17 (42 pairs, `pairs_v17.tsv`, seed 20270104, offset 37, `pairs_v16.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-21, 22-42): v17a on 0-3 after v16b, v17b on 12-15 after round 6's stage-A half `cls6c`
(`queue_v17.sh`). The same command with v16's seed, offset and exclusions reproduces `pairs_v16.tsv` byte for byte.

v18 (32 pairs, `pairs_v18.tsv`, seed 20270105, offset 38, `pairs_v17.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-16, 17-32): v18a on 12-15 after v17b, v18b on 0-3 after v17a (`queue_v18.sh`). The same command with
v17's seed, offset and exclusions reproduces `pairs_v17.tsv` byte for byte.

v19 (27 pairs, `pairs_v19.tsv`, seed 20270106, offset 39, `pairs_v18.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-14, 15-27): v19a on 12-15 after v18a, v19b on 0-3 after v18b (`queue_v19.sh`). The same command with
v18's seed, offset and exclusions reproduces `pairs_v18.tsv` byte for byte.

v20 (38 pairs, `pairs_v20.tsv`, seed 20270107, offset 40, `pairs_v19.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-19, 20-38): v20a on 12-15 after v19a, v20b on 16-19 from 19:25 on 2026-12-21, as round 6's stage C
wound down (`queue_v20.sh`; the first version waited for round 7 to finish and ran v20b on 8-11). The same command with v19's seed, offset and exclusions reproduces `pairs_v19.tsv` byte for byte.

v21 (29 pairs, `pairs_v21.tsv`, seed 20270108, offset 41, `pairs_v20.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-15, 16-29): v21a on floating cores 0-19 from about 20:00 on 2026-12-21 (the load had fallen to about 14),
v21b on 0-3 after v19b (`queue_v21.sh`). The same command with v20's seed, offset and exclusions reproduces
`pairs_v20.tsv` byte for byte.

v22 (24 pairs, `pairs_v22.tsv`, seed 20270109, offset 42, `pairs_v21.tsv` added to `--exclude-pairs`, `--dedup-by
macro`; split 1-12, 13-24): v22a on floating cores 0-19 from about 21:20 on 2026-12-21 (the load had fallen to about
11), v22b on 16-19 after v20b (`queue_v22.sh`). The same command with v21's seed, offset and exclusions reproduces
`pairs_v21.tsv` byte for byte.

v9b ran on the amd64 host, which stopped answering at about 12:20 on 2026-12-20 before its results could be collected;
it reran locally on floating cores (`local_compose.sh pairs_v9b.tsv cx_v9b 0-19 0-19`): `stage1_v9b.jsonl`, `stage2_v9b.jsonl`,
`select_v9b.tsv`, `select_v9b_r7.tsv`.

