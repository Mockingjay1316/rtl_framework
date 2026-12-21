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

# quick_cpu (ttsky25b), 20 ns (stage-B overflow cls4B3)
t_quick_cpu() { local PB=stageB3; g closure --design $P/ttsky25b__tt_um_quick_cpu --oracle R1 --controls SD4 R3 R5 D4R1 \
  --passing-recipes "R1, R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (64 pins, by up to 0.20 ns; weak 1x repair buffers drive 5 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R4, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1, R4, R6, R7 and D4R4 pass. R5 leaves 3 slew violations, R3 (R7 plus heuristic diodes) 12, SD4 14 and D4R1 26; the density perturbations leave 55-73." \
  --oracle-flow-sec 91.0; }

# drum_goekce (ttcad25a), 20 ns (stage-B overflow cls4B4): the default meets setup, but fixing its slew violations
# costs setup on AREA 0 synthesis; only DELAY 4 synthesis with R4 passes. R5 hit the 30-minute cap: not a control.
# The reference reads X from the 6 unbacked RAM addresses (10-15), about 12% of output bit-cycles; uo_out is checked
# on every other read.
t_drum_goekce() { local PB=stageB4; g closure --design $P/ttcad25a__tt_um_drum_goekce --oracle D4R4 --controls R4 R6 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 15 nets violate max transition (162 pins, by up to 0.54 ns; weak 1x repair buffers drive all 15)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND only D4R4 passes. Leaving out 1x buffers fixes slew but costs setup on AREA 0 synthesis: R4 misses setup by 1.00 ns, R7 by 0.54 ns and R3 by 0.44 ns (R3 also leaves 44 slew violations). R6 leaves 11 slew violations, R1 53, D4R1 64 and SD4 99, and R5 reached the 30-minute cap; the density perturbations leave 130-173." \
  --oracle-flow-sec 199.0; }

# save_buffer_hash_table (ttcad25a), 20 ns (stage-C overflow cls4C2)
t_save_buffer_hash_table() { local PC=stageC2; g closure --design $P/ttcad25a__tt_um_save_buffer_hash_table --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (64 pins, by up to 0.36 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 11 slew violations, R1 22 and SD4 42, and the density perturbations 71-86." \
  --oracle-flow-sec 95.0; }

# BNN (ttsky25a), 20 ns
t_bnn() { g closure --design $P/ttsky25a__tt_um_BNN --oracle R1 --controls SD4 D4R1 R3 \
  --passing-recipes "R1, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (108 pins, by up to 0.57 ns; weak 1x repair buffers drive 9 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1, R4, R5, R6, R7 and D4R4 pass. SD4 leaves 18 slew violations, D4R1 58 and R3 (R7 plus heuristic diodes) 232, and the density perturbations 99-114." \
  --oracle-flow-sec 85.0; }

# jacob_kebaso_4bit_cpu (ttsky26b), 20 ns (stage-B overflow cls4B5): an easy one; DELAY 4 synthesis alone passes, and so
# do the repair recipes except R1 and R6
t_jacob_kebaso_cpu() { local PB=stageB5; g closure --design $P/ttsky26b__tt_um_jacob_kebaso_4bit_cpu --oracle SD4 --controls R1 R6 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (44 pins, by up to 0.62 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Most recipes pass: SD4, R3, R4, R5, R7, D4R1 and D4R4. R1 and R6 leave 21 slew violations each and the density perturbations 33, so the task is easy but not noise." \
  --oracle-flow-sec 69.0; }

# four_bit_nn_accel (ttsky26c), 20 ns (overflows cls4B2 and cls4C2). R5 runs out of memory: not a control.
t_four_bit_nn_accel() { local PB=stageB2 PC=stageC2; g closure --design $P/ttsky26c__tt_um_four_bit_nn_accel --oracle R1 --controls SD4 D4R1 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (43 pins, by up to 0.09 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1, R3, R4, R6, R7 and D4R4 pass. D4R1 leaves 18 slew violations and SD4 33, R5 runs out of memory (8 GB) in the post-placement repair, and the density perturbations leave 43." \
  --oracle-flow-sec 82.0; }

# bit_serial_cpu_top (ttsky25a), 20 ns (stage-C overflow cls4C2): slew only; DELAY 4 synthesis with R1 fixes it
t_bit_serial_cpu() { local PC=stageC2; g closure --design $P/ttsky25a__tt_um_bit_serial_cpu_top --oracle D4R1 --controls SD4 R1 R6 R4 \
  --passing-recipes "D4R1, D4R4, R5" --cls tool-limited \
  --fail-note "the flow finishes but 17 nets violate max transition (177 pins, by up to 0.43 ns; weak 1x repair buffers drive 12 of them, logic cells 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4, R5")" \
  --oracle-note "$FOUND D4R1, D4R4 and R5 (DELAY 1 synthesis) pass. Every repair recipe on AREA 0 synthesis leaves slew violations: R4 and R7 5, R1 and R6 11, R3 76; SD4 leaves 64, and the density perturbations 166-181." \
  --oracle-flow-sec 128.0; }

# dma (ttsky25a, RVCE-ECE), 20 ns (stage-C overflow cls4C2)
t_dma() { local PC=stageC2; g closure --design $P/ttsky25a__tt_um_dma --oracle R1 --controls SD4 D4R1 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (17 pins, by up to 0.13 ns; logic cells drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1, R3, R4, R5, R6, R7 and D4R4 pass. SD4 leaves 9 slew violations and D4R1 16, and the density perturbations 9-26." \
  --oracle-flow-sec 59.0; }

# shiho_space_invaders (ttsky26a), 20 ns (stage-B overflow cls4B4). Utilization 64.7% against a configured 60%: all
# four density perturbations are raised to 65% and repeat the starting config, so t+1..t+4 ran (noise_eff/clampC7).
t_space_invaders() { local PB=stageB4; g closure --design $P/ttsky26a__tt_um_shiho_space_invaders --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 17 nets violate max transition (180 pins, by up to 0.26 ns; weak 1x repair buffers drive 16 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R7, D4R1 and D4R4 pass. R6 leaves 10 slew violations, R5 33, R1 and SD4 39 each, and R3 (R7 plus heuristic diodes) 76. $(clamp 64.7 60 65 180 66-69 "187-228")" \
  --oracle-flow-sec 99.0; }

# galois_lfsr16 (ttsky26b), 20 ns
t_galois_lfsr16() { g closure --design $P/ttsky26b__tt_um_galois_lfsr16 --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (143 pins, by up to 0.49 ns; weak 1x repair buffers drive all 13)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R1 and R6 leave 11 slew violations each and SD4 55, and the density perturbations 94-143." \
  --oracle-flow-sec 57.0; }

# dinukuk_MYVGA_GLIDER (ttsky26a), 20 ns (overflows cls4B4 and cls4C2): DELAY 4 synthesis alone passes; on AREA 0
# synthesis, leaving out 1x buffers costs setup
t_myvga_glider() { local PB=stageB4 PC=stageC2; g closure --design $P/ttsky26a__tt_um_dinukuk_MYVGA_GLIDER --oracle SD4 --controls R1 R6 R4 R5 \
  --passing-recipes "SD4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.28 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, R7 (with 0.00 ns of setup slack), D4R1 and D4R4 pass. R3 misses setup by 0.06 ns, R4 by 0.34 ns and R5 by 0.38 ns; R6 leaves 9 slew violations and R1 18, and the density perturbations 22-44." \
  --oracle-flow-sec 59.0; }

# isa084_uart_servo (ttsky26a), 20 ns (overflows cls4B4 and cls4C2). On AREA 0 synthesis every repair recipe (R1, R3,
# R4, R6, R7) runs out of memory in RepairDesignPostGPL (7 GiB): not controls. Only D4R4 passes.
t_isa084_uart_servo() { local PB=stageB4 PC=stageC2; g closure --design $P/ttsky26a__tt_um_isa084_uart_servo --oracle D4R4 --controls D4R1 SD4 R5 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 14 nets violate max transition (150 pins, by up to 0.50 ns; weak 1x repair buffers drive all 14)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND only D4R4 passes. On AREA 0 synthesis the repair recipes R1, R3, R4, R6 and R7 run out of memory (8 GB) in the post-placement repair; D4R1 leaves 14 slew violations and SD4 49, R5 misses setup by 0.34 ns (3 slew violations left), and the density perturbations leave 87-150." \
  --oracle-flow-sec 88.0; }

# prog_clk_router (ttsky26b), 20 ns
t_prog_clk_router() { g closure --design $P/ttsky26b__tt_um_prog_clk_router --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (86 pins, by up to 0.07 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7, D4R1 and D4R4 pass. SD4 leaves 36 slew violations, R6 64, R3 (R7 plus heuristic diodes) 70 and R1 131, and the density perturbations 51-108." \
  --oracle-flow-sec 62.0; }

# janane2802_mac_unit (ttsky26e, RVCE-ECE), 20 ns (stage-B overflow cls4B7): an easy one; DELAY 4 synthesis alone
# passes, and so does every other recipe but R4
t_janane_mac_unit() { local PB=stageB7; g closure --design $P/ttsky26e__tt_um_janane2802_mac_unit --oracle SD4 --controls R4 \
  --passing-recipes "SD4, R1, R3, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (44 pins, by up to 0.20 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R1, R3, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND every recipe but R4 passes: R4 fixes slew but misses setup by 0.28 ns (R3, R5 and R7 pass with 0.44-0.56 ns to spare). The density perturbations leave 33-44 slew violations, so the task is easy but not noise." \
  --oracle-flow-sec 68.0; }

# nightplumeaki_tinypipcore (ttsky26a), 20 ns (overflows cls4B4 and cls4C2)
t_tinypipcore() { local PB=stageB4 PC=stageC2; g closure --design $P/ttsky26a__tt_um_nightplumeaki_tinypipcore --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (59 pins, by up to 0.07 ns; logic cells drive 4 of them, weak 1x repair buffers 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. R6 leaves 7 slew violations, R1 14, D4R1 22 and SD4 42, and the density perturbations 69-71." \
  --oracle-flow-sec 88.0; }

# ojas_sharma_imperial_ttcpu (ttsky26a), 20 ns (overflows cls4B4 and cls4C2)
t_imperial_ttcpu() { local PB=stageB4 PC=stageC2; g closure --design $P/ttsky26a__tt_um_ojas_sharma_imperial_ttcpu --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (65 pins, by up to 0.13 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R7 and D4R4 pass. R5 leaves 2 slew violations, D4R1 14, R6 22, R1 33 and SD4 36, and the density perturbations 65-76." \
  --oracle-flow-sec 68.0; }

# fabianpg3_comb_filter (ttsky26d), 20 ns (stage-B overflow cls4B5)
t_comb_filter() { local PB=stageB5; g closure --design $P/ttsky26d__tt_um_fabianpg3_comb_filter --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (95 pins, by up to 0.10 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7 and D4R4 pass. R6 leaves 7 slew violations, R3 (R7 plus heuristic diodes) and D4R1 14 each, SD4 22 and R1 28, and the density perturbations 66-86." \
  --oracle-flow-sec 64.0; }

# rowantylerr_RC_TDC (ttsky26a), 20 ns (overflows cls4B4 and cls4C2)
t_rc_tdc() { local PB=stageB4 PC=stageC2; g closure --design $P/ttsky26a__tt_um_rowantylerr_RC_TDC --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 19 nets violate max transition (208 pins, by up to 0.29 ns; weak 1x repair buffers drive 18 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 10 slew violations, R3 (R7 plus heuristic diodes) 12, SD4 44 and R1 66, and the density perturbations 120-152." \
  --oracle-flow-sec 104.0; }

# project_fpu (ttsky26e, Abiram543), 40 ns (stage-B overflow cls4B7)
t_project_fpu() { local PB=stageB7; g closure --design $P/ttsky26e__tt_um_project_fpu --oracle R1 --controls SD4 D4R1 R5 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (55 pins, by up to 0.05 ns; weak 1x repair buffers drive all 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1, R3, R4, R6, R7 and D4R4 pass. D4R1 leaves 12 slew violations, R5 17 and SD4 28, and the density perturbations 31-53." \
  --oracle-flow-sec 104.0; }

# erika24 (ttsky26b, "TinyFarm"), 20 ns (overflows cls4B5 and cls4C2): like drum_goekce, fixing the slew violations
# costs setup on AREA 0 synthesis; only DELAY 4 synthesis with R4 passes
t_erika24() { local PB=stageB5 PC=stageC2; g closure --design $P/ttsky26b__tt_um_erika24 --oracle D4R4 --controls R4 R6 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 26 nets violate max transition (281 pins, by up to 0.33 ns; weak 1x repair buffers drive all 26)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND only D4R4 passes. Leaving out 1x buffers fixes slew but costs setup on AREA 0 synthesis: R4 and R7 miss setup by 0.18 ns and R3 by 0.23 ns. R5 leaves 9 slew violations, D4R1 12, SD4 27, R6 61 and R1 91, and the density perturbations 227-231." \
  --oracle-flow-sec 95.0; }

# reyhaha999_skykey (ttsky26e), 20 ns (stage-B overflow cls4B7)
t_skykey() { local PB=stageB7; g closure --design $P/ttsky26e__tt_um_reyhaha999_skykey --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 18 nets violate max transition (181 pins, by up to 0.49 ns; weak 1x repair buffers drive 15 of them, logic cells 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. R6 leaves 7 slew violations, R1 14, SD4 31 and D4R1 46, and the density perturbations 132-174." \
  --oracle-flow-sec 91.0; }

# lstm_wakeword (ttsky26b), 20 ns (overflows cls4B5 and cls4C2): an easy one; DELAY 4 synthesis alone passes, and so do
# the repair recipes except R1 and R6
t_lstm_wakeword() { local PB=stageB5 PC=stageC2; g closure --design $P/ttsky26b__tt_um_lstm_wakeword --oracle SD4 --controls R1 R6 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (110 pins, by up to 0.17 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Most recipes pass: SD4, R3, R4, R5, R7, D4R1 and D4R4. R6 leaves 8 slew violations and R1 16, and the density perturbations 108-141, so the task is easy but not noise." \
  --oracle-flow-sec 66.0; }

# hdc_classifier (ttsky26c, RVCE-ECE), 20 ns (overflows cls4B2 and cls4C2): an easy one; DELAY 4 synthesis alone passes,
# and so do the repair recipes except R1 and D4R1
t_hdc_classifier() { local PB=stageB2 PC=stageC2; g closure --design $P/ttsky26c__tt_um_hdc_classifier --oracle SD4 --controls R1 D4R1 \
  --passing-recipes "SD4, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (42 pins, by up to 0.11 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND Most recipes pass: SD4, R3, R4, R5 (with 0.36 ns of setup slack), R6, R7 and D4R4. D4R1 leaves 12 slew violations and R1 14, and the density perturbations 37-47, so the task is easy but not noise." \
  --oracle-flow-sec 54.0; }

# manasvibhat_bloom_filter (ttsky26c, RVCE-ECE), 20 ns (overflows cls4B2 and cls4C3): R7 (R4 with post-GRT resizer
# timing) passes with 1.34 ns of setup slack, and D4R4
t_bloom_filter() { local PB=stageB2 PC=stageC3; g closure --design $P/ttsky26c__tt_um_manasvibhat_bloom_filter --oracle R7 --controls R4 R3 SD4 D4R1 \
  --passing-recipes "R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 31 nets violate max transition (332 pins, by up to 0.66 ns; weak 1x repair buffers drive all 31)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R7, D4R4")" \
  --oracle-note "$FOUND R7 and D4R4 pass. R5 leaves 2 slew violations and R4 6 (R7 adds post-GRT resizer timing to R4), D4R1 28, SD4 33, R3 (R7 plus heuristic diodes) 80, R6 154 and R1 332; the density perturbations leave 299-361." \
  --oracle-flow-sec 90.0; }

# joram200 (ttsky26c, a Kalman filter accelerator), 20 ns (overflows cls4B2 and cls4C2): the design fills 78% of the
# core; only R4 passes, and DELAY 4 synthesis does not fit
t_joram200() { local PB=stageB2 PC=stageC2; g closure --design $P/ttsky26c__tt_um_joram200 --oracle R4 --controls R7 R6 R1 R3 \
  --passing-recipes "R4" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (115 pins, by up to 0.23 ns; weak 1x repair buffers drive 10 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4")" \
  --oracle-note "$FOUND Only R4 passes, with 0.43 ns of setup slack. R7 (R4 plus post-GRT resizer timing) leaves 4 slew violations, R6 42, R1 99 and R3 116. DELAY 4 synthesis does not fit: D4R4 exceeds 100% utilization at global placement, and SD4 and D4R1 fail detailed placement during clock-tree synthesis; R5 stops at the 7 GiB memory cap in post-GPL repair. $(clamp 78.2 60 79 115 80-83 "119-154")" \
  --oracle-flow-sec 151.0; }

# aesa_brain (ttsky26e, kennanlau), 20 ns (overflows cls4B8): R4, R7 and D4R4 pass
t_aesa_brain() { local PB=stageB8; g closure --design $P/ttsky26e__tt_um_aesa_brain --oracle R4 --controls R5 R3 R6 SD4 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 22 nets violate max transition (233 pins, by up to 0.31 ns; weak 1x repair buffers drive all 22)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. R5 leaves 7 slew violations and misses setup by 0.53 ns (DELAY 1 synthesis), SD4 42, D4R1 44, R6 46, R3 (R7 plus heuristic diodes) 51 and R1 121; the density perturbations leave 228-239." \
  --oracle-flow-sec 137.0; }

# Not added: axi4lite_top (ttsky26a, cccir/ttsky-CCCIR_AXI_Lite) is a copy of round 3's sriaxi4lite_top
# (closure-sriaxi4lite_top, cyrilprasannarajp/Sri_Shakti_Ins_AXI_lite): the same RTL file for file but for tt_um_* names,
# the same config and the same 4 slew violations (research/task_gen/classify/dup_check.py).

# top (ttsky26a, Hazem-Marar/APU: an approximate logic unit), 20 ns (overflows cls4B6 and cls4C2): an easy one;
# DELAY 4 synthesis alone passes, and so does every other recipe but R1. The macro name is generic, so the task is named
# after the repo
t_hazem_marar_apu() { local PB=stageB6 PC=stageC2; g closure --name closure-hazem_marar_apu --design $P/ttsky26a__tt_um_top --oracle SD4 --controls R1 \
  --passing-recipes "SD4, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.18 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but R1 passes: SD4, R3, R4, R5, R6, R7, D4R1 and D4R4. R1 leaves 14 slew violations and the density perturbations 44-77, so the task is easy but not noise." \
  --oracle-flow-sec 47.0; }

# usu_AXIS_MVMul (ttsky26a, an AXI-Stream matrix-vector multiplier), 20 ns (overflows cls4B6 and cls4C2): only D4R4
# passes; leaving out 1x buffers fixes slew but costs setup on AREA 0 synthesis
t_usu_axis_mvmul() { local PB=stageB6 PC=stageC2; g closure --design $P/ttsky26a__tt_um_usu_AXIS_MVMul --oracle D4R4 --controls R4 R3 D4R1 SD4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 15 nets violate max transition (154 pins, by up to 0.32 ns; weak 1x repair buffers drive 14 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. The recipes that leave out 1x buffers on AREA 0 synthesis fix slew but miss setup: R3 by 0.32 ns, R4 and R7 by 0.81 ns, and R5 (DELAY 1 synthesis) by 0.97 ns with 11 slew violations. D4R1 leaves 75 slew violations, R6 40, R1 134 and SD4 140; the density perturbations leave 113-161." \
  --oracle-flow-sec 80.0; }

# duarte_diamantino_lifi_tx (ttsky26e, a Li-Fi transmitter), 20 ns: R4 and most other recipes pass; SD4, R1 and R6 fail
t_lifi_tx() { g closure --design $P/ttsky26e__tt_um_duarte_diamantino_lifi_tx --oracle R4 --controls SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.31 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. SD4 and R6 leave 11 slew violations each and R1 22, and the density perturbations 22-44." \
  --oracle-flow-sec 60.0; }

# zenith_tx26 (ttsky26a, ethernit14/zenith-tx26), 20 ns (overflows cls4B6 and cls4C2)
t_zenith_tx26() { local PB=stageB6 PC=stageC2; g closure --design $P/ttsky26a__tt_um_zenith_tx26 --oracle R4 --controls R6 R3 SD4 R1 \
  --passing-recipes "R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 16 nets violate max transition (168 pins, by up to 0.47 ns; weak 1x repair buffers drive 15 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 42 slew violations, R3 (R7 plus heuristic diodes) and SD4 96 each, and R1 101; the density perturbations leave 143-169." \
  --oracle-flow-sec 65.0; }

# ew_iqmag (ttsky26e, kennanlau/ttsky26d-asic1a-iqmag: an I/Q magnitude estimator), 20 ns: R4, R3, R7 and D4R4 pass
t_ew_iqmag() { g closure --design $P/ttsky26e__tt_um_ew_iqmag --oracle R4 --controls D4R1 SD4 R6 R1 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 21 nets violate max transition (227 pins, by up to 0.39 ns; weak 1x repair buffers drive all 21)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R7 and D4R4 pass. D4R1 leaves 4 slew violations, R6 32, SD4 55 and R1 80, and the density perturbations 213-261; R5 stops at the 7 GiB memory cap in post-GPL repair." \
  --oracle-flow-sec 71.0; }

# Nay0805_detector_de_patrones_generados_aleatoreamente (ttsky26b, a pattern detector), 20 ns (overflows cls4B6 and cls4C2)
t_nay0805_detector() { local PB=stageB6 PC=stageC2; g closure --design $P/ttsky26b__tt_um_Nay0805_detector_de_patrones_generados_aleatoreamente --oracle R4 --controls SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (11 pins, by 0.033 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. SD4 leaves 11 slew violations, R6 22 and R1 33, and the density perturbations 11-22." \
  --oracle-flow-sec 54.0; }

# auth_dmac (ttsky26b, thkaratzas/TinyTapeout-DMA-Controller-AUTh: a DMA controller), 15.15 ns (its TT clock; overflows
# cls4B6 and cls4C2): R4 and most other recipes pass; SD4, R1 and R6 fail
t_auth_dmac() { local PB=stageB6 PC=stageC2; g closure --design $P/ttsky26b__tt_um_auth_dmac --oracle R4 --controls SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (44 pins, by up to 0.14 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. SD4 leaves 22 slew violations, R6 32 and R1 54, and the density perturbations 22-55." \
  --oracle-flow-sec 69.0; }

# fc_pong_ai (ttsky26e, FabioCoutinho/tt_pongAI_prj), 20 ns: the design fills 62% of the core, so its density
# perturbations are clamped (noise_eff/clampC9). R6 (R1 without diodes) passes where R1 does not
t_fc_pong_ai() { g closure --design $P/ttsky26e__tt_um_fc_pong_ai --oracle R6 --controls R1 R3 D4R1 SD4 \
  --passing-recipes "R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 31 nets violate max transition (331 pins, by up to 0.46 ns; weak 1x repair buffers drive 29 of them, logic cells 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R6, R7, D4R4")" \
  --oracle-note "$FOUND R4, R6, R7 and D4R4 pass. R5 leaves 8 slew violations, R1 (R6 plus heuristic diodes) 10, R3 (R7 plus heuristic diodes) and D4R1 22 each, and SD4 47. $(clamp 62.1 60 63 331 64-67 "302-324")" \
  --oracle-flow-sec 118.0; }

# urish_rings (ttsky26c, urish/tt-rings), 20 ns (overflows cls4B5 and cls4C2): the default misses setup on one
# register-to-output path by 0.03 ns; only the recipes with DELAY 4 synthesis fix it
t_urish_rings() { local PB=stageB5 PC=stageC2; g closure --design $P/ttsky26c__tt_um_urish_rings --oracle SD4 --controls R1 R6 R4 R7 \
  --passing-recipes "SD4, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on a register-to-output path (-0.03 ns, 1 endpoint)" \
  --origin-note 'This comes from the fourth classification round (`research/task_gen/README.md` §1, "Classification round 4"): the starting config misses setup on a register-to-output path, four density perturbations fail too, and of the library recipes only the three with DELAY 4 synthesis fix it, so the' \
  --provenance-note "$(prov "SD4, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, D4R1 and D4R4 pass. On AREA 0 synthesis the recipes that leave out 1x buffers miss setup (R5 and R7 by 0.24 ns, R3 by 0.26 ns, R4 by 0.61 ns), and R1 and R6 meet it but leave 22 and 11 slew violations. The density perturbations leave 11 slew violations each, and n+1 also misses setup by 0.02 ns." \
  --oracle-flow-sec 64.0; }

# SpiralBL0CK_rot13_encoder (ttsky26d), 20 ns (overflows cls4B5 and cls4C2): R4, R3, R5, R7 and D4R4 pass
t_rot13_encoder() { local PB=stageB5 PC=stageC2; g closure --design $P/ttsky26d__tt_um_SpiralBL0CK_rot13_encoder --oracle R4 --controls D4R1 R6 SD4 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.30 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. D4R1 leaves 3 slew violations, R6 10, SD4 33 and R1 54, and the density perturbations 65-99." \
  --oracle-flow-sec 67.0; }

# alu_secuencial (ttsky26d, vicvicvarunis/Tiny-Tapeout-Design-ALU-prefixadder), 20 ns (overflows cls4B5 and cls4C2): the
# design fills 63% of the core, so its density perturbations are clamped (noise_eff/clampC11)
t_alu_secuencial() { local PB=stageB5 PC=stageC2; g closure --design $P/ttsky26d__tt_um_alu_secuencial --oracle R4 --controls R6 SD4 R3 D4R1 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (95 pins, by up to 0.69 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. R6 leaves 8 slew violations, SD4 9, R3 (R7 plus heuristic diodes) and D4R1 12 each, R1 16 and R5 54. $(clamp 63.4 60 64 95 65-68 "96-129")" \
  --oracle-flow-sec 80.0; }

# cesarJHF_CalcuChiquita (ttsky26d, a calculator on VGA), 20 ns (overflows cls4B5 and cls4C2): an easy one; every recipe
# but SD4 passes
t_calcuchiquita() { local PB=stageB5 PC=stageC2; g closure --design $P/ttsky26d__tt_um_cesarJHF_CalcuChiquita --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.10 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes: R1, R3, R4, R5, R6, R7, D4R1 and D4R4. SD4 leaves 10 slew violations and the density perturbations 11-22, so the task is easy but not noise." \
  --oracle-flow-sec 54.0; }

# osrodas007_3shield_dycde_v1 (ttsky26d), 20 ns (overflows cls4B8 and cls4C2): an easy one; every recipe but SD4 passes
t_osrodas007_3shield() { local PB=stageB8 PC=stageC2; g closure --design $P/ttsky26d__tt_um_osrodas007_3shield_dycde_v1 --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.13 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes: R1, R3, R4, R5, R6, R7, D4R1 and D4R4. SD4 leaves 11 slew violations and the density perturbations 22-33, so the task is easy but not noise." \
  --oracle-flow-sec 54.0; }

# sahil_qspi_sram (ttsky26d, rakhinitin/tt_sky_QSPI_SRAM: a QSPI SRAM controller), 20 ns (overflows cls4B8 and cls4C2)
t_sahil_qspi_sram() { local PB=stageB8 PC=stageC2; g closure --design $P/ttsky26d__tt_um_sahil_qspi_sram --oracle R4 --controls D4R1 R3 SD4 R6 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (30 pins, by up to 0.39 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7 and D4R4 pass. D4R1 leaves 36 slew violations, R3 (R7 plus heuristic diodes) 52, SD4 83, R6 84 and R1 260, and the density perturbations 38-57." \
  --oracle-flow-sec 72.0; }

# trewlyvuive_4bitcomp (ttsky26d, trewly/ttsky-verilog-4bitcomp), 50 ns (its TT clock; overflows cls4B8 and cls4C2):
# R4 and D4R4 pass
t_trewlyvuive_4bitcomp() { local PB=stageB8 PC=stageC2; g closure --design $P/ttsky26d__tt_um_trewlyvuive_4bitcomp --oracle R4 --controls R5 R7 R6 SD4 \
  --passing-recipes "R4, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (6 pins, by up to 0.08 ns; a weak 1x repair buffer drives one, a logic cell the other)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, D4R4")" \
  --oracle-note "$FOUND R4 and D4R4 pass. R5 leaves 2 slew violations, R7 (R4 plus post-GRT resizer timing) 5, R6 17, R3 (R7 plus heuristic diodes) 28, SD4 36, R1 68 and D4R1 144; the density perturbations leave 3-8." \
  --oracle-flow-sec 102.0; }

# justice_lif (ttsky26e, JusticeRebrovich/tt-lif-neuron), 20 ns (overflows cls4B7 and cls4C2): only D4R4 passes; the
# design fills 61% of the core, so its density perturbations are clamped (noise_eff/clampC13)
t_justice_lif() { local PB=stageB7 PC=stageC2; g closure --design $P/ttsky26e__tt_um_justice_lif --oracle D4R4 --controls D4R1 SD4 R4 R6 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 16 nets violate max transition (172 pins, by up to 0.24 ns; weak 1x repair buffers drive all 16)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. The recipes that leave out 1x buffers on AREA 0 synthesis miss setup: R3 by 0.46 ns (28 slew violations left), R7 by 0.48 ns, R4 by 0.83 ns and R5 by 0.95 ns (4); R6 leaves 20 slew violations, SD4 and D4R1 34 each, and R1 40. $(clamp 61.0 60 62 172 63-66 "120-153")" \
  --oracle-flow-sec 174.0; }

# sidisnotacoder_approx_mult (ttsky26e, RVCE-ECE: an approximate/exact Dadda multiplier), 20 ns (overflows cls4B7 and
# cls4C4): only DELAY 4 synthesis with repair passes
t_approx_mult() { local PB=stageB7 PC=stageC4; g closure --design $P/ttsky26e__tt_um_sidisnotacoder_approx_mult --oracle D4R1 --controls SD4 R4 R7 R6 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 24 nets violate max transition (253 pins, by up to 0.49 ns; weak 1x repair buffers drive all 24)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. R4 and R7 leave 5 slew violations each, SD4 22, R6 30, R3 (R7 plus heuristic diodes) 38 and R1 60, and the density perturbations 244-282; R5 stops at the 7 GiB memory cap in post-GPL repair." \
  --oracle-flow-sec 80.0; }

# nityashah1811_cnn_accel (ttsky26e, nityashah1811/tt-cnn-accel), 25 ns (its TT clock; overflows cls4B7 and cls4C2):
# only R4 and R7 pass
t_nityashah_cnn_accel() { local PB=stageB7 PC=stageC2; g closure --design $P/ttsky26e__tt_um_nityashah1811_cnn_accel --oracle R4 --controls R5 D4R4 R3 R6 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 46 nets violate max transition (468 pins, by up to 0.81 ns; weak 1x repair buffers drive 40 of them, logic cells 6), and 1 pin violates max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. D4R4 leaves 2 slew violations, R5 3, R3 (R7 plus heuristic diodes) 44, D4R1 82, R6 92, SD4 126 and R1 208, and the density perturbations 408-452." \
  --oracle-flow-sec 141.0; }

# Not added: tt09's tt_um_project (stewedbeef, a LIF neuron; R4 passes the gate-level screen): its clock divider has
# no reset, so the neuron's enable and every uo_out bit are X in simulation after reset (31,928 of 95,784 output
# bit-cycles); the check would compare only the constant uio_out and uio_oe.
# Not added (no clean control: every recipe passes, SD4 included; only the density perturbations fail): roy1707018,
# traffic_ctrl, led_matrix_driver, namramazhar_popcnt_shiftreg, pmendoza_ieee_tinyscan, pulse_stretcher,
# happy_birthday.
# Not added: wokwi_422960078645704705 (ttcad25a; SD4 passes, R5 is the only failing recipe): the SD4 netlist fails the
# gate-level screen (3,991 mismatches; X from cycle 9 where the RTL drives 0x4c).
# Not added (no clean control: every recipe passes, SD4 included): ALU_Porca, synapticrw_lif_neuron.
# Not added (noise: n-2, n-1 and n+2 pass): bovi_cable_tester. (noise: n+1 passes): stopwatchtop.

TASKS="koushik_riscv i2c digital_clock nlanderso_morse fp_id puf quick_cpu drum_goekce save_buffer_hash_table bnn jacob_kebaso_cpu four_bit_nn_accel bit_serial_cpu dma space_invaders galois_lfsr16 myvga_glider isa084_uart_servo prog_clk_router janane_mac_unit tinypipcore imperial_ttcpu comb_filter rc_tdc project_fpu erika24 skykey lstm_wakeword hdc_classifier bloom_filter joram200 aesa_brain hazem_marar_apu usu_axis_mvmul lifi_tx zenith_tx26 ew_iqmag nay0805_detector auth_dmac fc_pong_ai urish_rings rot13_encoder alu_secuencial calcuchiquita osrodas007_3shield sahil_qspi_sram trewlyvuive_4bitcomp justice_lif approx_mult nityashah_cnn_accel"

for t in ${@:-$TASKS}; do "t_$t"; done
