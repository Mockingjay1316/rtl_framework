#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 9: closure tasks from the fifth classification round,
# research/task_gen/classify/round2.py on the next draw of TT designs, research/task_gen/data/classify/cls5/).
# 134 TT designs that TT's own metrics mark dirty ran the default flow at their TT clock (stage A); the ones that
# complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where a stage-B recipe passes ran R3, R5, SD4,
# D4R1, R6, R7 and four density perturbations of the starting config (stage C). As in batches 7 and 8, a design whose
# density perturbations all fail (more above the raised target where global placement raises it) and where a library
# recipe passes is "tool-limited"; the controls are recipes that fail, except ones that reach the memory cap. Each
# oracle flow passed the grader's gate-level check (classify/gl_screen.py) before its task was made.
# SRC = where the research outputs were produced.
# usage: build_batch9.sh [task ...]   (tasks: see TASKS below; default all). Re-running regenerates a task with a new
# hidden seed, so name only the tasks to (re)build. PB/PC point prov() at an overflow stage file (e.g. PB=stageB2).
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_r5
D=research/task_gen/data/classify/cls5
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
ORIGIN='This is the "tool-limited" class of the fifth classification round (`research/task_gen/README.md` §1, "Classification round 5"): the design meets setup with room to spare at its TT clock, four density perturbations of the starting config fail the same way, and a known recipe fixes it, so the'
prov() { echo "- Classification round 5: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 134 designs; \`${PB:-stageB}_flows.jsonl\`: R1, R4, D4R4; \`${PC:-stageC}_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
ALL6="the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4"
FOUND="It was found by the fifth classification round, which ran $ALL6 on this design."
# clamp <utilization %> <configured density %> <raised target %> <slew pins of the clamped runs> <t+K range %> <what they leave>
clamp() { echo "The design fills $1% of the core, more than its configured $2% placement density, so global placement raises the target to $3% (GPL-0302); the four density perturbations n-2..n+2 ask for at most that target and place exactly as the starting config does ($4 slew violations each); four perturbations above that target ($5%, \`research/task_gen/data/classify/noise_eff/\`) leave $6."; }


# mroblesh (tt09, mroblesh1/tt09-ece-110), 20 ns: DELAY 4 synthesis alone passes; the recipes that leave out 1x buffers
# on AREA 0 synthesis fix slew but miss setup narrowly
t_mroblesh() { g closure --design $P/tt09__tt_um_mroblesh --oracle SD4 --controls R1 R4 R3 R7 \
  --passing-recipes "SD4, R5, R6, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (11 pins, by 0.010 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R5, R6, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, R5, R6, D4R1 and D4R4 pass. R3, R4 and R7 fix slew but miss setup (R3 by 0.03 ns, R4 and R7 by 0.09 ns), R1 leaves 14 slew violations, and the density perturbations 8-11." \
  --oracle-flow-sec 55.0; }

# UartMain (ttcad25a, gantover/tt10-verilog-gantover: a UART), 20 ns: R6 and most other recipes pass; SD4, R1 and R3 fail
t_uartmain() { g closure --design $P/ttcad25a__tt_um_UartMain --oracle R6 --controls SD4 R1 R3 \
  --passing-recipes "R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (31 pins, by up to 0.30 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R6, R7, D4R1 and D4R4 pass. R1 leaves 16 slew violations, SD4 22 and R3 (R7 plus heuristic diodes) 42, and the density perturbations 22-52." \
  --oracle-flow-sec 70.0; }

# Not added: tt09's Nishanth_RISCV (Nishanth2969/TT_RISCV) is a copy of KoushikCSN_RISCV (closure-koushikcsn_riscv,
# batch 8): the same 14 RTL files but for the top module's name, and the same failure (research/task_gen/classify/dup_check.py).
# Not added: tt09's riscv_mini (RickGao/RISC-V-Mini) is the same design again: its top includes alu.v and register.v, which
# are KoushikCSN_RISCV's alu2.v and register2.v, the only files that top uses; the tops differ in comments, and every recipe
# gives the same result.

TASKS="mroblesh uartmain"
for t in ${@:-$TASKS}; do "t_$t"; done
