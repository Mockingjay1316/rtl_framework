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
    python3 adapter/generate.py compose --instance "$INST/$name" --comp-a "$C/comp/$a" --comp-b "$C/comp/$b" \
      --oracle "$rec" --controls R4 --oracle-flow-sec "$wall" --out "$OUT" \
      --data-note "search records \`research/task_gen/data/compose/${DATA:-v1}/\` (pairs, stage 1 and 2, selection \`$(basename "$SEL")\`)"
  done
done
