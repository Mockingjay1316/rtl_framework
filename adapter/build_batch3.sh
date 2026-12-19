#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 3: composite tasks from new pairs, research/task_gen/compose,
# pairs drawn by a seeded round-robin over the component pool; instances selected by compose/select.py).
# Each line of $SEL (select.py --tsv output) with status VALID becomes one task; the oracle recipe is the one
# the passing oracle variant used (oracle -> none, oracle_R4 -> R4, oracle_R5 -> R5). SRC = where the research outputs are.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
C=$SRC/compose
for SEL in "$@"; do
  INST=$(dirname "$SEL")/inst
  tail -n +2 "$SEL" | while IFS=$'\t' read -r name status oracle wall ref_setup trap base_r4 a b pa pb; do
    [ "$status" = VALID ] || continue
    case "$oracle" in oracle) rec=none ;; oracle_R4) rec=R4 ;; oracle_R5) rec=R5 ;; *) continue ;; esac
    python3 adapter/generate.py compose --instance "$INST/$name" --comp-a "$C/comp/$a" --comp-b "$C/comp/$b" \
      --oracle "$rec" --controls R4 --oracle-flow-sec "$wall" --out "$OUT" \
      --data-note "search records \`research/task_gen/data/compose/v1/\` (pairs, stage 1 and 2, selection \`$(basename "$SEL")\`)"
  done
done
