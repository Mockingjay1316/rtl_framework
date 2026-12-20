#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 6: closure tasks from the second classification round,
# research/task_gen/classify/round2.py). 211 TT designs that TT's own metrics mark dirty ran the default flow at
# their TT clock (stage A); the ones that complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where
# a stage-B recipe passes ran R3, R5, SD4, D4R1, R6, R7 and four density perturbations of the starting config
# (stage C). A design whose density perturbations all fail and where R4 passes is "tool-limited" as in batch 1;
# the controls are the recipes that fail. Records: research/task_gen/data/classify/cls2/. SRC = where the
# research outputs were produced.
# usage: build_batch6.sh [task ...]   (tasks: skyking uart_mvm customalu; default all). Re-running regenerates a
# task with a new hidden seed, so name only the tasks to (re)build.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_scan
D=research/task_gen/data/classify/cls2
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
ORIGIN='This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the design meets setup with room to spare at its TT clock, four density perturbations of the starting config fail the same way, and a known recipe fixes it, so the'
prov() { echo "- Classification round 2: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 211 designs; \`stageB_flows.jsonl\`: R1, R4, D4R4; \`stageC_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
DEPR="The starting config sets the deprecated OpenLane 1 variable \`PL_TARGET_DENSITY\` (0.6); LibreLane translates it and lets it override \`PL_TARGET_DENSITY_PCT\`, so the density perturbations moved that variable."

# NicklausThompson_SkyKing, 20 ns
t_skyking() { g closure --design $P/tt08__tt_um_NicklausThompson_SkyKing --oracle R4 --controls R1 R6 SD4 R5 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 18 nets violate max transition (191 pins, by up to 0.52 ns; weak 1x repair buffers drive them, one net also carries inserted antenna diodes)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4" "$DEPR")" \
  --oracle-note "It was found by the second classification round, which ran the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4 on this design. R3, R4, R7, D4R1 and D4R4 pass; R4's setup slack is +0.22 ns (D4R1 and D4R4 keep +6.2 to +6.5 ns). R1 leaves 109 slew violations, R6 87, SD4 42 and R5 6." \
  --oracle-flow-sec 85.2; }

# uart_mvm, 20 ns
t_uart_mvm() { g closure --design $P/tt09__tt_um_uart_mvm --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (88 pins, by up to 0.24 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4" "$DEPR")" \
  --oracle-note "It was found by the second classification round, which ran the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4 on this design. All but R1, R6 and SD4 pass. R1 leaves 22 slew violations, R6 21 and SD4 9." \
  --oracle-flow-sec 71.0; }

# customalu, 20 ns
t_customalu() { g closure --design $P/ttsky25a__tt_um_customalu --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (136 pins, by up to 0.57 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4" "R5 (DELAY 1 synthesis) makes post-placement design repair exceed the 8 GB memory limit.")" \
  --oracle-note "It was found by the second classification round, which ran the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4 on this design. R3, R4, R7, D4R1 and D4R4 pass. R1 leaves 42 slew violations, R6 15 and SD4 13; R5's post-placement repair is killed at 8 GB." \
  --oracle-flow-sec 58.3; }

for t in "${@:-skyking uart_mvm customalu}"; do for u in $t; do "t_$u"; done; done
