#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 10: closure tasks from the sixth classification round,
# research/task_gen/classify/round2.py on the parts of the TT pool rounds 3-5 left out, research/task_gen/data/classify/cls6/).
# 344 TT designs (46 over 8,000 cells that TT's own metrics mark dirty, 298 of at most 8,000 cells that TT's metrics
# mark clean) ran the default flow at their TT clock (stage A); the ones that
# complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where a stage-B recipe passes ran R3, R5, SD4,
# D4R1, R6, R7 and four density perturbations of the starting config (stage C). As in batches 7-9, a design whose
# density perturbations all fail (more above the raised target where global placement raises it) and where a library
# recipe passes is "tool-limited"; the controls are recipes that fail, except ones that reach the memory cap. Each
# oracle flow passed the grader's gate-level check (classify/gl_screen.py) before its task was made.
# SRC = where the research outputs were produced.
# usage: build_batch10.sh [task ...]   (tasks: see TASKS below; default all). Re-running regenerates a task with a new
# hidden seed, so name only the tasks to (re)build. PB/PC point prov() at an overflow stage file (e.g. PB=stageB2).
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_r6
D=research/task_gen/data/classify/cls6
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
ORIGIN='This is the "tool-limited" class of the sixth classification round (`research/task_gen/README.md` §1, "Classification round 6"): the design meets setup with room to spare at its TT clock, four density perturbations of the starting config fail the same way, and a known recipe fixes it, so the'
prov() { echo "- Classification round 6: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 344 designs; \`${PB:-stageB}_flows.jsonl\`: R1, R4, D4R4; \`${PC:-stageC}_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
ALL6="the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4"
FOUND="It was found by the sixth classification round, which ran $ALL6 on this design."
# clamp <utilization %> <configured density %> <raised target %> <slew pins of the clamped runs> <t+K range %> <what they leave>
clamp() { echo "The design fills $1% of the core, more than its configured $2% placement density, so global placement raises the target to $3% (GPL-0302); the four density perturbations n-2..n+2 ask for at most that target and place exactly as the starting config does ($4 slew violations each); four perturbations above that target ($5%, \`research/task_gen/data/classify/noise_eff/\`) leave $6."; }


# crispy_vga (tt08, JamesTimothyMeech/James-Meech-TT08-Demoscene), 20 ns: TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves slew violations
t_crispy_vga() { g closure --design $P/tt08__tt_um_crispy_vga --oracle R4 --controls SD4 R6 R3 R1 \
  --passing-recipes "R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 16 nets violate max transition (170 pins, by up to 0.57 ns; weak 1x repair buffers drive all 16)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R7, D4R1 and D4R4 pass. SD4 leaves 8 slew violations, R6 11, R3 (R7 plus heuristic diodes) 14 and R1 22, and the density perturbations 185-202; R5 stops at the 7 GiB memory cap in post-GPL repair." \
  --oracle-flow-sec 60.0; }

# yuri_panchul_sea_battle_vga_game (tt08, yuri-panchul/tt08-sea-battle-vga-game), 20 ns: TT's metrics mark it clean;
# LibreLane 3.0.17's default flow meets setup by only 0.37 ns and leaves slew violations. R4 and R7 fix slew but miss
# setup; R3 (R7 plus heuristic diodes), R5 and D4R4 pass
t_sea_battle() { g closure --design $P/tt08__tt_um_yuri_panchul_sea_battle_vga_game --name closure-yuri_panchul_sea_battle --oracle D4R4 --controls R4 R7 R6 D4R1 \
  --passing-recipes "R3, R5, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 20 nets violate max transition (213 pins, by up to 0.60 ns; weak 1x repair buffers drive 19 of them, a logic cell 1), and setup is met by only 0.37 ns" \
  --origin-note 'This comes from the sixth classification round (`research/task_gen/README.md` §1, "Classification round 6"): the starting config meets setup by only 0.37 ns and leaves slew violations, four density perturbations fail too, and the library recipes that fix the slew violations on AREA 0 synthesis without diodes or DELAY 1 miss setup, so the' \
  --provenance-note "$(prov "R3, R5, D4R4")" \
  --oracle-note "$FOUND R3, R5 and D4R4 pass. R4 and R7 fix every slew violation but miss setup by 0.38 ns; R6 leaves 17 slew violations, D4R1 34, R1 42 and SD4 53, and the density perturbations 212-246." \
  --oracle-flow-sec 118.0; }

# Not added (no clean control: every recipe passes, SD4 included): dpmunit.

TASKS="crispy_vga sea_battle"
for t in ${@:-$TASKS}; do "t_$t"; done
