#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 3: composite tasks from new pairs, research/task_gen/compose,
# pairs drawn by a seeded round-robin over the component pool; instances selected by compose/select.py).
# Each line of $SEL (select.py --tsv output) with status VALID becomes one task; the oracle recipe is the one
# the passing oracle variant used (oracle -> none, oracle_R4 -> R4, oracle_R7 -> R7, oracle_R5 -> R5). SRC = where the research outputs are.
#
# Invocations behind datasets/sky130-pd (second round: each selection file is in research/task_gen/data/compose/v1/):
#   adapter/build_batch3.sh $SRC/compose/remote_v1/select_a.tsv       # chunk A: 7 tasks
#   adapter/build_batch3.sh $SRC/compose/cx_v1c/select_c.tsv          # chunk C: 6 tasks
#   adapter/build_batch3.sh $SRC/compose/remote_v1b/select_b.tsv      # chunk B: 6 tasks (before its R5 pass)
#   adapter/build_batch3.sh $SRC/compose/remote_v1b/select_b_rvce.tsv # chunk B: rvce_uart_crc_cmd + chiuhanhui
#       regenerated after compose.py learned to drop committed virtualenvs (test/venv, 168 MB)
#   adapter/build_batch3.sh $SRC/compose/remote_v1b/select_b_cfib.tsv # chunk B: the two cfib_demo pairs,
#       regenerated after compose.py learned to drop test outputs the component does not track (3 frame dumps)
#   adapter/build_batch3.sh $SRC/compose/remote_v1b/select_b_r5.tsv   # chunk B: 1 task rescued by R5
#   adapter/build_batch3.sh $SRC/compose/cx_v1c/select_c_r5.tsv       # chunk C: 3 tasks rescued by R5
#   adapter/build_batch3.sh $SRC/compose/cx_v1d/select_d.tsv          # chunk D: 10 tasks
#   adapter/build_batch3.sh $SRC/compose/cx_v1d/select_d_r5.tsv       # chunk D: 1 task rescued by R5
# Third round (records in research/task_gen/data/compose/v2/):
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v2a/select_v2a.tsv  # chunk v2a: 14 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/remote_v2c/select_v2c.tsv  # chunk v2c (amd64): 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v2b/select_v2b.tsv  # chunk v2b: 13 tasks
# Fourth round (v3 pairs; records also in research/task_gen/data/compose/v2/):
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v3a/select_v3a.tsv  # chunk v3a: 13 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v3b/select_v3b.tsv  # chunk v3b: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v3c/select_v3c.tsv  # chunk v3c: 8 tasks (bennett_miller + approximate_mac skipped: no LICENSE)
# Fifth round (v4 pairs; records also in research/task_gen/data/compose/v2/):
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v4a/select_v4a.tsv  # chunk v4a: 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v4a/select_v4a_r7.tsv  # v4a R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v4b/select_v4b.tsv  # chunk v4b: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v4b/select_v4b_r7.tsv  # v4b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v4c/select_v4c.tsv  # chunk v4c: 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v5a/select_v5a.tsv  # chunk v5a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v5a_fix/select_v5a_fix_r7.tsv  # v5a include-clash rerun, R7: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v5b/select_v5b.tsv  # chunk v5b: 12 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v5b/select_v5b_r7.tsv  # v5b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v5c/select_v5c.tsv  # chunk v5c: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v6a/select_v6a.tsv  # chunk v6a (run on amd64): 15 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v6b/select_v6b.tsv  # chunk v6b: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v6b/select_v6b_r7.tsv  # v6b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v6c/select_v6c.tsv  # chunk v6c (run on amd64): 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v6c/select_v6c_r7.tsv  # v6c R7 pass (run locally): 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v7a/select_v7a.tsv  # chunk v7a: 12 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v7b/select_v7b.tsv  # chunk v7b: 13 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v7c/select_v7c.tsv  # chunk v7c: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v8a/select_v8a.tsv  # chunk v8a: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v8a/select_v8a_r7.tsv  # v8a R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v9a/select_v9a.tsv  # chunk v9a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v9a/select_v9a_r7.tsv  # v9a R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v9c/select_v9c.tsv  # chunk v9c (run locally): 8 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v9c/select_v9c_r7.tsv  # v9c R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v10a/select_v10a.tsv  # chunk v10a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v10b/select_v10b.tsv  # chunk v10b: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v10c/select_v10c.tsv  # chunk v10c: 10 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v11a/select_v11a.tsv  # chunk v11a: 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v10c/select_v10c_r7.tsv  # v10c R7 pass: 2 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v11a/select_v11a_r7.tsv  # v11a R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v9b/select_v9b.tsv  # chunk v9b (local rerun): 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v9b/select_v9b_r7.tsv  # v9b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v12a/select_v12a.tsv  # chunk v12a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v11c/select_v11c.tsv  # chunk v11c: 13 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v12b/select_v12b.tsv  # chunk v12b: 8 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v12b/select_v12b_r7.tsv  # v12b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v11b/select_v11b.tsv  # chunk v11b: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v13a/select_v13a.tsv  # chunk v13a: 17 tasks, of which 2 repeat
#     committed tasks' blocks and are not kept (compose/dedup.py; select_v13a_dedup.tsv lists the other 15)
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v13b/select_v13b_dedup.tsv  # chunk v13b: 16 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v11b/select_v11b_r7.tsv  # v11b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v13a/select_v13a_r7.tsv  # v13a R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v13b/select_v13b_r7.tsv  # v13b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v12c/select_v12c_dedup.tsv  # chunk v12c: 8 tasks (9 valid, 1 repeat dropped)
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v14a/select_v14a_dedup.tsv  # chunk v14a: 8 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v12c/select_v12c_r7.tsv  # v12c R7 passes: 2 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v14a/select_v14a_r7.tsv  # v14a R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v14b/select_v14b_dedup.tsv  # chunk v14b: 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v14b/select_v14b_r7.tsv  # v14b R7 pass: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v15b/select_v15b_dedup.tsv  # chunk v15b: 16 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v15a/select_v15a_dedup.tsv  # chunk v15a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v16a/select_v16a_dedup.tsv  # chunk v16a: 15 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v16b/select_v16b_dedup.tsv  # chunk v16b: 12 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v16b/select_v16b_r7.tsv  # chunk v16b's R7 rescue: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v17b/select_v17b_dedup.tsv  # chunk v17b: 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v17b/select_v17b_r7.tsv  # chunk v17b's R7 rescues: 2 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v17a/select_v17a_dedup.tsv  # chunk v17a: 12 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v17a/select_v17a_r7.tsv  # chunk v17a's R7 rescue: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v18a/select_v18a_dedup.tsv  # chunk v18a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v19a/select_v19a_dedup.tsv  # chunk v19a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v19a/select_v19a_r7.tsv  # chunk v19a's R7 rescue: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v18b/select_v18b_dedup.tsv  # chunk v18b: 8 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v18b/select_v18b_r7.tsv  # chunk v18b's R7 rescues: 2 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v20b/select_v20b_dedup.tsv  # chunk v20b: 12 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v20b/select_v20b_r7.tsv  # chunk v20b's R7 rescues: 2 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v21a/select_v21a_dedup.tsv  # chunk v21a: 13 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v20a/select_v20a_dedup.tsv  # chunk v20a: 12 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v19b/select_v19b_dedup.tsv  # chunk v19b: 6 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v19b/select_v19b_r7.tsv  # chunk v19b's R7 rescue: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v22a/select_v22a_dedup.tsv  # chunk v22a: 9 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v22a/select_v22a_r7.tsv  # chunk v22a's R7 rescue: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v22b/select_v22b_dedup.tsv  # chunk v22b: 4 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v21b/select_v21b_dedup.tsv  # chunk v21b: 8 tasks
# v23 on (the wider component pool, pool_v3; records in research/task_gen/data/compose/v3/):
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_01/select_v23_01_dedup.tsv  # chunk v23_01: 13 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_03/select_v23_03_dedup.tsv  # chunk v23_03: 11 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_04/select_v23_04_dedup.tsv  # chunk v23_04: 13 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_02/select_v23_02_dedup.tsv  # chunk v23_02: 10 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_05/select_v23_05_dedup.tsv  # chunk v23_05: 8 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_05/select_v23_05_r7.tsv  # chunk v23_05's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_06/select_v23_06_dedup.tsv  # chunk v23_06: 13 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_08/select_v23_08_dedup.tsv  # chunk v23_08: 13 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_10/select_v23_10_dedup.tsv  # chunk v23_10: 11 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_07/select_v23_07_dedup.tsv  # chunk v23_07: 13 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_12/select_v23_12_dedup.tsv  # chunk v23_12: 7 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_09/select_v23_09_dedup.tsv  # chunk v23_09: 11 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_14/select_v23_14_dedup.tsv  # chunk v23_14: 7 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_15/select_v23_15_dedup.tsv  # chunk v23_15: 12 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_15/select_v23_15_r7.tsv  # chunk v23_15's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_13/select_v23_13_dedup.tsv  # chunk v23_13: 12 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_13/select_v23_13_r7.tsv  # chunk v23_13's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_11/select_v23_11_dedup.tsv  # chunk v23_11: 11 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_16/select_v23_16_dedup.tsv  # chunk v23_16: 7 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v23_16/select_v23_16_r7.tsv  # chunk v23_16's R7 rescue: 1 task
# v24 on (pool_v4; records also in research/task_gen/data/compose/v3/):
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_03/select_v24_03_dedup.tsv  # chunk v24_03: 12 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_01/select_v24_01_r7.tsv  # chunk v24_01's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_03/select_v24_03_r7.tsv  # chunk v24_03's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_02/select_v24_02_dedup.tsv  # chunk v24_02: 11 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_02/select_v24_02_r7.tsv  # chunk v24_02's R7 rescue: 1 task
# v24 resumed on 2026-12-22 at 12:29, after the disk cleanup (v24_01 from its records; v24_04 .. v24_14 rerun):
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_01/select_v24_01_dedup.tsv  # chunk v24_01: 14 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_08/select_v24_08_dedup.tsv  # chunk v24_08: 9 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_08/select_v24_08_r7.tsv  # chunk v24_08's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_05/select_v24_05_dedup.tsv  # chunk v24_05: 17 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_07/select_v24_07_dedup.tsv  # chunk v24_07: 15 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_10/select_v24_10_dedup.tsv  # chunk v24_10: 7 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_06/select_v24_06_dedup.tsv  # chunk v24_06: 17 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_09/select_v24_09_dedup.tsv  # chunk v24_09: 14 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_11/select_v24_11_dedup.tsv  # chunk v24_11: 14 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_04/select_v24_04_dedup.tsv  # chunk v24_04: 15 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_04/select_v24_04_r7.tsv  # chunk v24_04's R7 rescue: 1 task
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_12/select_v24_12_dedup.tsv  # chunk v24_12: 12 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_14/select_v24_14_dedup.tsv  # chunk v24_14: 6 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_13/select_v24_13_dedup.tsv  # chunk v24_13: 15 tasks
#   DATA=v3 adapter/build_batch3.sh $SRC/compose/cx_v24_13/select_v24_13_r7.tsv  # chunk v24_13's R7 rescue: 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v8b/select_v8b.tsv  # chunk v8b: 11 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v8b/select_v8b_r7.tsv  # v8b R7 pass: 2 tasks
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v8c/select_v8c.tsv  # chunk v8c (run on amd64): 10 tasks
# R7 pass (oracle + R7 where oracle + R4 failed on hold only; research/task_gen/compose/r7_cands.py):
#   adapter/build_batch3.sh $SRC/compose/cx_v1c/select_v1c_r7.tsv  # 1 task
#   DATA=v2 adapter/build_batch3.sh $SRC/compose/cx_v2b/select_v2b_r7.tsv $SRC/compose/remote_v2c/select_v2c_r7.tsv \
#     $SRC/compose/cx_v3b/select_v3b_r7.tsv $SRC/compose/cx_v3c/select_v3c_r7.tsv  # 5 tasks
# Re-running a selection regenerates its tasks with new hidden seeds, so already validated tasks are not re-run.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
C=$SRC/compose
for SEL in "$@"; do
  INST=$(dirname "$SEL")/inst
  tail -n +2 "$SEL" | while IFS=$'\t' read -r name status oracle wall ref_setup trap base_r4 a b pa pb; do
    [ "$status" = VALID ] || continue
    case "$oracle" in oracle) rec=none ;; oracle_R4) rec=R4 ;; oracle_R7) rec=R7 ;; oracle_R5) rec=R5 ;; *) continue ;; esac
    # the component columns come from select.py --stage1; without them licenses and the test-output filter are lost
    [ -d "$C/comp/$a" ] && [ -d "$C/comp/$b" ] || { echo "$name: no component dirs ('$a', '$b'): run select.py with --stage1" >&2; exit 1; }
    # a task redistributes both components: one without a LICENSE file is skipped (generate.py would refuse it).
    # This drops approximate_mac (no LICENSE upstream): its three earlier compose tasks were removed on 2026-12-19.
    [ -f "$C/comp/$a/LICENSE" ] && [ -f "$C/comp/$b/LICENSE" ] || { echo "$name: skipped, a component has no LICENSE file" >&2; continue; }
    # an oracle beyond R4 says what the reference SDC + R4 left (from the same chunk's stage-2 records)
    note=""
    case "$rec" in R7|R5) note=$(python3 - "$(dirname "$SEL")/stage2.jsonl" "$name" "$rec" <<'PY'
import json, sys
f, name, rec = sys.argv[1:]
r = [json.loads(l) for l in open(f)]
r = [x for x in r if x["name"] == name and x["variant"] == "oracle_R4"][-1]["ref"]
bad = []
if r["ws_setup"] < 0: bad.append(f"worst setup slack {r['ws_setup']:+.2f} ns")
if r["ws_hold"] < 0: bad.append(f"worst hold slack {r['ws_hold']:+.2f} ns")
if r.get("slew_vio"): bad.append(f"{r['slew_vio']} slew violations")
if r.get("cap_vio"): bad.append(f"{r['cap_vio']} cap violations")
print(f"With R4 instead of {rec}, the reference STA still fails ({', '.join(bad)}).")
PY
) ;; esac
    python3 adapter/generate.py compose --instance "$INST/$name" --comp-a "$C/comp/$a" --comp-b "$C/comp/$b" \
      --oracle "$rec" --controls R4 --oracle-flow-sec "$wall" --out "$OUT" ${note:+--oracle-note "$note"} \
      --data-note "search records \`research/task_gen/data/compose/${DATA:-v1}/\` (pairs, stage 1 and 2, selection \`$(basename "$SEL")\`)"
  done
done
