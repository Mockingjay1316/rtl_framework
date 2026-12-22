#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 11: closure tasks from the seventh classification round,
# research/task_gen/classify/round2.py on the designs rounds 3-6 left in repos already prepared,
# research/task_gen/data/classify/cls7/). 12 TT designs whose RTL differs from every design prepared before from their
# repo ran the default flow at their TT clock (stage A); the ones that complete but fail signoff ran R1, R4 and D4R4
# (stage B); the ones where a stage-B recipe passes ran R3, R5, SD4, D4R1, R6, R7 and four density perturbations of the
# starting config (stage C). As in batches 7-10, a design whose density perturbations all fail and where a library
# recipe passes is "tool-limited"; the controls are recipes that fail, except ones that reach the memory cap. Each
# oracle flow passed the grader's gate-level check (classify/gl_screen.py) before its task was made.
# SRC = where the research outputs were produced.
# usage: build_batch11.sh [task ...]   (tasks: see TASKS below; default all). Re-running regenerates a task with a new
# hidden seed, so name only the tasks to (re)build.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_r7
D=research/task_gen/data/classify/cls7
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
prov() { echo "- Classification round 7: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 12 designs; \`stageB_flows.jsonl\`: R1, R4, D4R4; \`stageC_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
ALL7="the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4"
FOUND="It was found by the seventh classification round, which ran $ALL7 on this design."


# rebeccargb_styler (ttcad25a, RebeccaRGB/styler), 20 ns: TT's metrics show slew violations too; LibreLane 3.0.17's default flow
# meets setup by 1.02 ns but leaves 17 slew violations. R4 and R7 fix the slew but miss setup; only D4R4 passes
t_rebeccargb_styler() { g closure --design $P/ttcad25a__tt_um_rebeccargb_styler --name closure-rebeccargb_styler --oracle D4R4 --controls R4 R7 R3 R5 R6 R1 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 17 nets violate max transition (172 pins, by up to 0.19 ns; weak 1x repair buffers drive all 17), and setup is met by only 1.02 ns" \
  --origin-note 'This comes from the seventh classification round (`research/task_gen/README.md` §1, "Classification round 7"): the starting config leaves slew violations, four density perturbations fail too, the repair recipes on AREA 0 synthesis either leave slew violations or fix them and miss setup, and DELAY 4 synthesis with repair (D4R4) fixes both, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R4 and R7 fix every slew violation but miss setup by 0.85 and 0.50 ns; R3 (R7 plus heuristic diodes) and R5 miss setup by 0.51 and 0.52 ns and leave 14 and 15 slew violations; R6, D4R1, SD4 and R1 meet setup but leave 11, 16, 39 and 41, and the density perturbations 128-199." \
  --oracle-flow-sec 77.0; }

# Not added: none (styler is the only stage-C design).

TASKS="rebeccargb_styler"
for t in ${@:-$TASKS}; do "t_$t"; done
