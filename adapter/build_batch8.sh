#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 8: closure tasks from the fourth classification round,
# research/task_gen/classify/round2.py on the next draw of TT designs, research/task_gen/data/classify/cls4/).
# 240 TT designs that TT's own metrics mark dirty ran the default flow at their TT clock (stage A); the ones that
# complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where a stage-B recipe passes ran R3, R5, SD4,
# D4R1, R6, R7 and four density perturbations of the starting config (stage C). As in batch 7, a design whose
# density perturbations all fail (more above the raised target where global placement raises it) and where a library
# recipe passes is "tool-limited"; the controls are recipes that fail, except ones that reach the memory cap. Each
# oracle flow passed the grader's gate-level check (classify/gl_screen.py) before its task was made.
# SRC = where the research outputs were produced.
# usage: build_batch8.sh [task ...]   (tasks: see TASKS below; default all). Re-running regenerates a task with a new
# hidden seed, so name only the tasks to (re)build. PB/PC point prov() at an overflow stage file (e.g. PB=stageB2).
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_r4
D=research/task_gen/data/classify/cls4
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
ORIGIN='This is the "tool-limited" class of the fourth classification round (`research/task_gen/README.md` §1, "Classification round 4"): the design meets setup with room to spare at its TT clock, four density perturbations of the starting config fail the same way, and a known recipe fixes it, so the'
prov() { echo "- Classification round 4: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 240 designs; \`${PB:-stageB}_flows.jsonl\`: R1, R4, D4R4; \`${PC:-stageC}_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
ALL6="the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4"
FOUND="It was found by the fourth classification round, which ran $ALL6 on this design."
# clamp <utilization %> <configured density %> <raised target %> <slew pins of the clamped runs> <t+K range %> <what they leave>
clamp() { echo "The design fills $1% of the core, more than its configured $2% placement density, so global placement raises the target to $3% (GPL-0302); the four density perturbations n-2..n+2 ask for at most that target and place exactly as the starting config does ($4 slew violations each); four perturbations above that target ($5%, \`research/task_gen/data/classify/noise_eff/\`) leave $6."; }

# KoushikCSN_RISCV, 20 ns: the default misses setup on an input-to-output path; only DELAY 4 synthesis fixes it
t_koushik_riscv() { g closure --design $P/tt09__tt_um_KoushikCSN_RISCV --oracle D4R1 --controls R6 R1 SD4 R4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on an input-to-output path (-0.79 ns, 1 endpoint), and 11 nets violate max transition (87 pins, by up to 0.12 ns; logic cells drive 8 of them, weak 1x repair buffers 3)" \
  --origin-note 'This comes from the fourth classification round (`research/task_gen/README.md` §1, "Classification round 4"): the starting config misses setup on an I/O path and leaves slew violations, four density perturbations fail too, and of the library recipes only the two with DELAY 4 synthesis fix it, so the' \
  --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. SD4 meets setup but leaves 56 slew violations. On AREA 0 synthesis every repair recipe misses setup: R6 by 0.26 ns (7 slew violations left), R1 by 0.31 ns (14), R3 by 0.62 ns (84), R7 by 0.70 ns, R4 by 0.82 ns and R5 by 1.23 ns (5). The density perturbations miss setup by 0.36-0.70 ns and leave 39-61 slew violations." \
  --oracle-flow-sec 119.0; }

# I2C (tt09), 20 ns. Utilization 59.5% against a configured 60%: n-2 and n-1 are raised to 60% and repeat the
# starting config, so n+3 and n+4 ran as well (noise_eff/noise4a).
t_i2c() { g closure --design $P/tt09__tt_um_I2C --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (143 pins, by up to 0.51 ns; weak 1x repair buffers drive 12 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R7, D4R1 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 28 slew violations and R5 fails detailed placement (DPL-0036); SD4 leaves 38, R6 55 and R1 91. The design fills 59.5% of the core, just under its configured 60% placement density, so global placement raises n-2 and n-1 (58% and 59%) to 60% (GPL-0302) and they place as the starting config does; n+1 and n+2 leave 132-167 slew violations, and two perturbations above them (n+3 and n+4, \`research/task_gen/data/classify/noise_eff/\`) leave 110-119." \
  --oracle-flow-sec 117.0; }

# digital_clock_example (tt09), 20 ns
t_digital_clock() { g closure --design $P/tt09__tt_um_digital_clock_example --oracle R1 --controls SD4 R5 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.49 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R1 passes, as does every other repair recipe but R5, which leaves 10 slew violations; SD4 leaves 22 and the density perturbations 44-66." \
  --oracle-flow-sec 107.0; }

# nlanderso_morse_code, 20 ns
t_nlanderso_morse() { g closure --design $P/ttsky26b__tt_um_nlanderso_morse_code --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.03 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R7 and D4R4 pass. R5 leaves 2 slew violations, SD4 8, D4R1 10, and R1 and R6 31 each; the density perturbations leave 11-48." \
  --oracle-flow-sec 100.0; }

# fp_id, 20 ns (overflow stage B). D4R4 reaches the memory cap: not a control.
t_fp_id() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_fp_id --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (106 pins, by up to 0.31 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7")" \
  --oracle-note "$FOUND R3, R4, R5 and R7 pass: the recipes that exclude 1x buffers. D4R1 leaves 12 slew violations, R6 22, R1 33 and SD4 53, and D4R4 runs out of memory (8 GB) in the post-placement repair; the density perturbations leave 116-128." \
  --oracle-flow-sec 127.0; }

# puf (ttsky26b), 20 ns: an LFSR-driven emulation of a ring-oscillator PUF, fully synchronous
t_puf() { g closure --design $P/ttsky26b__tt_um_puf --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (90 pins, by up to 0.33 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. R5 leaves 2 slew violations and R3 (R7 plus heuristic diodes) 22; R6 leaves 49, D4R1 55, R1 105 and SD4 106, and the density perturbations 74-93." \
  --oracle-flow-sec 95.0; }

# Not added: tt09's tt_um_project (stewedbeef, a LIF neuron; R4 passes the gate-level screen): its clock divider has
# no reset, so the neuron's enable and every uo_out bit are X in simulation after reset (31,928 of 95,784 output
# bit-cycles); the check would compare only the constant uio_out and uio_oe.

TASKS="koushik_riscv i2c digital_clock nlanderso_morse fp_id puf"

for t in ${@:-$TASKS}; do "t_$t"; done
