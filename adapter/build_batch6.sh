#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 6: closure tasks from the second classification round,
# research/task_gen/classify/round2.py). 211 TT designs that TT's own metrics mark dirty ran the default flow at
# their TT clock (stage A); the ones that complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where
# a stage-B recipe passes ran R3, R5, SD4, D4R1, R6, R7 and four density perturbations of the starting config
# (stage C). A design whose density perturbations all fail and where R4 passes is "tool-limited" as in batch 1;
# the controls are the recipes that fail. Records: research/task_gen/data/classify/cls2/. SRC = where the
# research outputs were produced.
# usage: build_batch6.sh [task ...]   (tasks: skyking uart_mvm customalu voting top_axis_uart cpu8 alu_bns d_monteiro;
# default all). Re-running regenerates a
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

ALL6="the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4"
OOM="is killed in post-placement design repair (OpenROAD grows past the 8 GB memory limit the agent and the verifier both have)"

# voting_machine, 20 ns: every repair recipe on AREA 0 synthesis runs out of memory; DELAY 4 synthesis alone passes
t_voting() { g closure --design $P/ttsky25a__tt_um_voting_machine --oracle SD4 --controls R4 R1 R5 \
  --passing-recipes "SD4, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.29 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4 passes (setup +6.39 ns), as do D4R1 and D4R4. Every repair recipe on the starting AREA 0 synthesis (R1, R3, R4, R6, R7) $OOM: it reaches 7 GiB there and 0.3 GiB after DELAY 4 synthesis. R5 (DELAY 1) completes but misses setup (-1.10 ns), and the density perturbations leave 22-33 slew violations." \
  --oracle-flow-sec 54.3; }

# top_axis_uart, 20 ns: DELAY 4 synthesis alone passes; R4 is 4 slew violations short
t_top_axis_uart() { g closure --design $P/ttsky25b__tt_um_top_axis_uart --oracle SD4 --controls R4 R6 R1 D4R1 \
  --passing-recipes "SD4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (45 pins, by up to 0.12 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R5, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4 passes (setup +11.27 ns), as do R5, R7 and D4R4. R4 leaves 4 slew violations (R7, which adds post-GRT resizer timing back, removes them), R6 13, D4R1 18, R1 60 and R3 150 plus an antenna violation; the density perturbations leave 21-28." \
  --oracle-flow-sec 63.3; }

# 8_bit_cpu, 20 ns: tool-limited like batch 1
t_cpu8() { g closure --design $P/ttsky26a__tt_um_8_bit_cpu --oracle R4 --controls R1 R6 SD4 R5 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (69 pins, by up to 0.17 ns; logic cells drive 4 of them and weak 1x repair buffers 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R7, D4R1 and D4R4 pass (R4's setup slack +1.21 ns). R1 leaves 22 slew violations, R6 11 and SD4 26; R5 misses setup (-0.34 ns); the density perturbations leave 83-93 slew violations." \
  --oracle-flow-sec 93.7; }

# alu_bns, 20 ns: setup on input-to-output paths plus slew; the 1x-buffer exclusion costs the I/O paths their setup
t_alu_bns() { g closure --design $P/ttsky26a__tt_um_alu_bns --oracle SD4 --controls R4 R7 R5 \
  --passing-recipes "SD4, R1, R6, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on two input-to-output paths (worst -0.56 ns) and 9 nets violate max transition (98 pins, by up to 0.27 ns; weak 1x repair buffers drive them)" \
  --origin-note 'This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the starting config misses setup only on input-to-output paths and leaves slew violations, four density perturbations fail the same way, and a known recipe fixes both, so the' \
  --provenance-note "$(prov "SD4, R1, R6, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4 passes (setup +3.34 ns), as do R1 and R6 (+0.19 and +0.26 ns), D4R1 and D4R4. R3, R4 and R7 remove the slew violations but miss setup on the two I/O paths (-0.03 ns), R5 misses by 0.40 ns, and the density perturbations leave both failures." \
  --oracle-flow-sec 55.0; }

# d_monteiro, 20 ns: the generic repair recipe without the 1x-buffer exclusion passes; R4 does not
t_d_monteiro() { g closure --design $P/ttsky26a__tt_um_d_monteiro --oracle R1 --controls R4 R7 SD4 D4R1 \
  --passing-recipes "R1, R6, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (135 pins, by up to 0.67 ns; weak 1x repair buffers drive 9 of them and logic cells 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R6, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R1, R6 and D4R4 pass. Excluding the 1x buffers does not help here: R4 and R7 leave 3 slew violations and R3 34. SD4 leaves 30, D4R1 14 and the density perturbations 125-146, and R5 $OOM." \
  --oracle-flow-sec 79.2; }

for t in "${@:-skyking uart_mvm customalu voting top_axis_uart cpu8 alu_bns d_monteiro}"; do for u in $t; do "t_$u"; done; done
