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

# algofoogle_vga (ttcad25a, algofoogle/ttihp25a-tt10-vga), 40 ns: only R4 and R7 pass. The design fills 60.2% of the
# core, so three of its density perturbations are clamped (noise_eff/clampC10)
t_algofoogle_vga() { g closure --design $P/ttcad25a__tt_um_algofoogle_vga --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 38 nets violate max transition (406 pins, by up to 0.69 ns; weak 1x repair buffers drive 36 of them, logic cells 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. R3 (R7 plus heuristic diodes) leaves 16 slew violations, R6 67, R1 121, SD4 199 and D4R1 264; D4R4 runs into the 30-minute cap in detailed routing and R5 stops at the 7 GiB memory cap in post-GPL repair. The design fills 60.2% of the core, more than its configured 60% placement density, so global placement raises the target to 61% (GPL-0302): n-2, n-1 and n+1 (which asks for exactly 61%) place as the starting config does (406 slew violations each), and only n+2 (62%) changes the placement (386); three perturbations above it (63-65%, \`research/task_gen/data/classify/noise_eff/\`) leave 296-373." \
  --oracle-flow-sec 115.0; }

# multiplier (ttcad25a, ChiranjitPatel/tt10-multiplier_UART_SPI: a Vedic multiplier behind UART and SPI), 20 ns: the
# default misses setup on input-to-output paths; only DELAY 4 synthesis with repair fixes it. The macro name is generic,
# so the task is named after the repo's owner
t_chiranjitpatel_multiplier() { g closure --name closure-chiranjitpatel_multiplier --design $P/ttcad25a__tt_um_multiplier --oracle D4R1 --controls SD4 R1 R6 R4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on input-to-output paths (-0.38 ns, 2 endpoints)" \
  --origin-note 'This comes from the fifth classification round (`research/task_gen/README.md` §1, "Classification round 5"): the starting config misses setup on input-to-output paths, four density perturbations fail too, and of the library recipes only the two with DELAY 4 synthesis and repair fix it, so the' \
  --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. SD4 meets setup but leaves 28 slew violations. On AREA 0 synthesis every repair recipe misses setup: R1 by 0.19 ns, R6 by 0.26 ns, R7 by 0.35 ns, R3 by 0.40 ns, R5 by 0.47 ns and R4 by 0.54 ns. The density perturbations miss setup by 0.36-0.89 ns." \
  --oracle-flow-sec 84.0; }

# will_keen_solitaire (ttsky25a, will-keen/tiny-tapeout), 20 ns: R7 (R4 with post-GRT resizer timing) and D4R4 pass
t_will_keen_solitaire() { g closure --design $P/ttsky25a__tt_um_will_keen_solitaire --oracle R7 --controls R4 R5 SD4 R3 \
  --passing-recipes "R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 25 nets violate max transition (262 pins, by up to 0.45 ns; weak 1x repair buffers drive 24 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R7, D4R4")" \
  --oracle-note "$FOUND R7 and D4R4 pass. R4 leaves 7 slew violations (R7 adds post-GRT resizer timing to R4), R5 16, SD4 29, R3 (R7 plus heuristic diodes) 52, D4R1 56, R6 82 and R1 222; the density perturbations leave 182-254." \
  --oracle-flow-sec 89.0; }

# mng2_2ncos (ttsky26a, mng2/tt09-wokwi), 20 ns (stage-B overflow cls5B2): the design fills 68% of the core, so its
# density perturbations are clamped (noise_eff/clampC12). R1, R4 and R7 pass
t_mng2_2ncos() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_mng2_2ncos --oracle R1 --controls R6 R3 SD4 \
  --passing-recipes "R1, R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (98 pins, by up to 0.17 ns; weak 1x repair buffers drive 8 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R4, R7")" \
  --oracle-note "$FOUND R1, R4 and R7 pass. R6 (R1 without diodes) leaves 11 slew violations, R3 (R7 plus heuristic diodes) 14, SD4 136 and D4R1 324; D4R4 runs into the 30-minute cap in detailed routing, and R5 fails detailed placement during clock-tree synthesis. $(clamp 68.2 60 69 98 70-73 "88-107")" \
  --oracle-flow-sec 80.0; }

# nebula (ttsky26a, Victorvkk38596/TTSKY26a_submission), 20 ns (stage-B overflow cls5B2)
t_nebula() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_nebula --oracle R4 --controls R6 R1 D4R1 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (83 pins, by up to 0.43 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. R6 leaves 11 slew violations, R1 and D4R1 22 each and SD4 33, and the density perturbations 66-107." \
  --oracle-flow-sec 94.0; }

# BFD100_Logic (ttsky26b, bekaben/BFD1000_LineFolower_SKY26b: a line follower), 20 ns (stage-B overflow cls5B2)
t_bfd100_logic() { local PB=stageB2; g closure --design $P/ttsky26b__tt_um_BFD100_Logic --oracle R4 --controls R3 R6 SD4 R1 \
  --passing-recipes "R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (41 pins, by up to 0.06 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7, D4R1 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 14 slew violations, R6 16, SD4 20 and R1 32, and the density perturbations 30-61." \
  --oracle-flow-sec 108.0; }

# fibonacci_JoaoBortolace (ttsky26a, JoaoBortolace/FibonacciCounter), 20 ns (stage-B overflow cls5B3)
t_fibonacci_joaobortolace() { local PB=stageB3; g closure --design $P/ttsky26a__tt_um_fibonacci_JoaoBortolace --oracle R4 --controls R6 R1 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (110 pins, by up to 0.16 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. SD4 leaves 26 slew violations, R6 56 and R1 95, and the density perturbations 87-173." \
  --oracle-flow-sec 75.0; }

# katomata (ttsky26a, kavsdev/kavi-26a), 20 ns (stage-B overflow cls5B3): only R4 passes; the design fills 64.6% of the
# core, so its density perturbations are clamped (noise_eff/clampC14)
t_katomata() { local PB=stageB3; g closure --design $P/ttsky26a__tt_um_katomata --oracle R4 --controls D4R4 R7 D4R1 SD4 \
  --passing-recipes "R4" --cls tool-limited \
  --fail-note "the flow finishes but 39 nets violate max transition (420 pins, by up to 0.38 ns; weak 1x repair buffers drive 38 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4")" \
  --oracle-note "$FOUND Only R4 passes. D4R4 leaves 3 slew violations, R7 12, D4R1 44, SD4 231, R6 250, R3 (R7 plus heuristic diodes) 285 and R1 450; R5 stops with an error in clock-tree synthesis. $(clamp 64.6 60 65 420 66-69 "338-473")" \
  --oracle-flow-sec 108.0; }

# Median_MAD (ttsky26c, RVCE-DrSSN/Median-MAD-Estimator), 20 ns (stage-B overflow cls5B2): only D4R4 and R5 pass; every
# recipe on AREA 0 synthesis without DELAY 1 runs post-GPL repair into the 7 GiB memory cap, so only D4R1 and SD4 are controls
t_median_mad() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_Median_MAD --oracle D4R4 --controls D4R1 SD4 \
  --passing-recipes "R5, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (108 pins, by up to 0.24 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R5, D4R4")" \
  --oracle-note "$FOUND R5 and D4R4 pass. D4R1 leaves 15 slew violations and SD4 64, and the density perturbations 104-117. R1, R3, R4, R6 and R7 stop at the 7 GiB memory cap in post-GPL repair (OpenROAD's repair_design), so they are not controls." \
  --oracle-flow-sec 88.0; }

# costinemanuelv_gps_daily_trigger (ttsky26c, costinemanuelv/ttsky-verilog-gps_daily_trigger), 20 ns (stage-B overflow
# cls5B2): only R4 and R7 pass; the design fills 70.1% of the core, so its density perturbations are clamped (noise_eff/clampC15)
t_gps_daily_trigger() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_costinemanuelv_gps_daily_trigger --oracle R4 --controls D4R4 R3 R6 SD4 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (99 pins, by up to 0.28 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. D4R4 leaves 6 slew violations, R3 (R7 plus heuristic diodes) 28, R6 32, SD4 50, D4R1 64 and R1 80; R5 stops with an error in post-CTS timing repair. $(clamp 70.1 60 71 99 72-75 "127-158")" \
  --oracle-flow-sec 90.0; }

# gina_env_monitor (ttsky26c, gfergusonQA/ttsky-gferguson-environmental-mapper), 20 ns (stage-B overflow cls5B2): only R7
# and D4R4 pass; the design fills 70.9% of the core, so its density perturbations are clamped (noise_eff/clampC16)
t_gina_env_monitor() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_gina_env_monitor --oracle R7 --controls R4 R6 R3 R1 \
  --passing-recipes "R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 26 nets violate max transition (272 pins, by up to 0.77 ns; weak 1x repair buffers drive 25 of them, a logic cell 1), and 1 pin violates max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R7, D4R4")" \
  --oracle-note "$FOUND R7 and D4R4 pass. R4 leaves 6 slew violations, R6 57, R3 (R7 plus heuristic diodes) 104, R1 130, SD4 131 and D4R1 269; R5 stops with an error in post-CTS timing repair. $(clamp 70.9 60 71 272 72-75 "282-294")" \
  --oracle-flow-sec 137.0; }

# lukasdragoste_vga_patterns (ttsky25b, LukasDragoste/TinyTapeout), 20 ns: the default misses setup on input-to-output
# paths and leaves slew violations; only D4R4 fixes both
t_lukasdragoste_vga_patterns() { g closure --design $P/ttsky25b__tt_um_lukasdragoste_vga_patterns --oracle D4R4 --controls D4R1 SD4 R4 R6 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on input-to-output paths (-0.73 ns, 4 endpoints), and 6 nets violate max transition (65 pins, by up to 0.59 ns; weak 1x repair buffers drive 5 of them, a hold delay cell 1)" \
  --origin-note 'This comes from the fifth classification round (`research/task_gen/README.md` §1, "Classification round 5"): the starting config misses setup on input-to-output paths and leaves slew violations, four density perturbations fail too, and of the library recipes only D4R4 (DELAY 4 synthesis with R4'"'"'s repair) fixes both, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R6 meets setup (by 0.08 ns) but leaves 7 slew violations; R1 leaves 7 and misses setup by 0.07 ns, R4 and R7 leave 7 and miss it by 0.40 and 0.39 ns, R3 (R7 plus heuristic diodes) leaves 24 (-0.36 ns) and R5 15 (-1.66 ns); SD4 and D4R1 meet setup but leave 34 and 58; the density perturbations leave 35-78 and miss setup by 0.76-1.17 ns." \
  --oracle-flow-sec 78.0; }

# markr_transientshaper (ttsky25b, mark-renker/transient_shaper), 20 ns
t_markr_transientshaper() { g closure --design $P/ttsky25b__tt_um_markr_transientshaper --oracle R4 --controls R6 R1 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (28 pins, by up to 0.09 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 10 slew violations, R1 32 and SD4 39, and the density perturbations 27-32." \
  --oracle-flow-sec 46.0; }

# morse (ttsky25b, yphoenixs/morse_code_tto), 20 ns; named after its repo (tt_um_morse is generic, and other morse-code
# designs have tasks)
t_yphoenixs_morse() { g closure --design $P/ttsky25b__tt_um_morse --name closure-yphoenixs_morse --oracle R4 --controls R6 D4R4 SD4 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (95 pins, by up to 0.21 ns; weak 1x repair buffers drive 8 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R1 pass. D4R4 leaves 6 slew violations, R6 19, SD4 49 and R1 66, and the density perturbations 44-73." \
  --oracle-flow-sec 103.0; }

# SollysLe_mac_8bits (ttsky26b, sollys2/tt-mac-8bit), 20 ns: only R4 passes; the design fills 70.3% of the core, so its
# density perturbations are clamped (noise_eff/clampC17), and the DELAY recipes fail detailed placement
t_sollysle_mac_8bits() { g closure --design $P/ttsky26b__tt_um_SollysLe_mac_8bits --oracle R4 --controls R7 R6 R1 R3 \
  --passing-recipes "R4" --cls tool-limited \
  --fail-note "the flow finishes but 28 nets violate max transition (291 pins, by up to 0.38 ns; weak 1x repair buffers drive all 28)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4")" \
  --oracle-note "$FOUND Only R4 passes, with 0.31 ns of setup slack. R7 leaves 3 slew violations, R6 13, R1 26 and R3 (R7 plus heuristic diodes) 102; D4R1, D4R4 and R5 stop with detailed placement errors (DPL-0036) and SD4 reaches the 30-minute cap in detailed routing, so they are not controls. $(clamp 70.3 60 71 291 72-75 "238-264")" \
  --oracle-flow-sec 184.0; }

# basic8 (ttsky26b, SalihOmerOngun/tt-basic-processor-project), 20 ns: the default meets setup by only 1.07 ns and leaves
# slew violations; the recipes that leave out 1x buffers fix most of the slew but miss setup, and only D4R4 fixes both
t_basic8() { g closure --design $P/ttsky26b__tt_um_basic8 --name closure-salihomerongun_basic8 --oracle D4R4 --controls R4 R7 R6 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 27 nets violate max transition (232 pins, by up to 0.38 ns; weak 1x repair buffers drive 20 of them, logic cells 7), and setup is met by only 1.07 ns" \
  --origin-note 'This comes from the fifth classification round (`research/task_gen/README.md` §1, "Classification round 5"): the starting config meets setup by only 1.07 ns and leaves slew violations, four density perturbations fail too, the library recipes that leave out 1x buffers on AREA 0 synthesis miss setup, and only D4R4 fixes both, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R4 and R7 leave 5 slew violations each and miss setup by 1.02 and 0.98 ns, R3 (R7 plus heuristic diodes) leaves 176 (-0.91 ns) and R5 44 (-1.09 ns); R6, SD4, D4R1 and R1 meet setup but leave 26, 51, 96 and 126 slew violations; the density perturbations leave 203-227." \
  --oracle-flow-sec 142.0; }

# bn_lif_evan (ttsky26b, EvanGibsonSmith/ttsky-verilog-egs), 20 ns: the default meets setup by only 0.50 ns and leaves
# slew violations; the recipes that leave out 1x buffers fix the slew but miss setup, and only DELAY 4 synthesis with
# repair fixes both
t_bn_lif_evan() { g closure --design $P/ttsky26b__tt_um_bn_lif_evan --name closure-evangibsonsmith_bn_lif --oracle D4R1 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (118 pins, by up to 0.34 ns; weak 1x repair buffers drive all 11), and setup is met by only 0.50 ns" \
  --origin-note 'This comes from the fifth classification round (`research/task_gen/README.md` §1, "Classification round 5"): the starting config meets setup by only 0.50 ns and leaves slew violations, four density perturbations fail too, the library recipes that leave out 1x buffers on AREA 0 synthesis fix the slew but miss setup, and only the two with DELAY 4 synthesis and repair fix both, so the' \
  --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. R4, R5 and R7 fix every slew violation but miss setup by 0.25-0.27 ns, and R3 (R7 plus heuristic diodes) leaves 40 (-0.25 ns); R6, R1 and SD4 meet setup but leave 8, 40 and 52 slew violations, and the density perturbations 143-162." \
  --oracle-flow-sec 92.0; }

# snn_afib_detector (ttsky26b, AdvaittejPS/vspace-snn-afib-detector), 20 ns: the design fills 62.4% of the core, so its
# density perturbations are clamped (noise_eff/clampC18)
t_snn_afib_detector() { g closure --design $P/ttsky26b__tt_um_snn_afib_detector --oracle R4 --controls D4R1 R5 R6 SD4 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (55 pins, by up to 0.31 ns; weak 1x repair buffers drive 4 of them, logic cells 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R7 and D4R4 pass. D4R1 and R5 leave 12 slew violations each, R6 59, SD4 63 and R1 112. $(clamp 62.4 60 63 55 64-67 "44-74")" \
  --oracle-flow-sec 61.0; }

# vedam_dual_port_ram (ttsky26c, yoyo1203/Dual-Port-Ram), 20 ns (stage-B twin cls5B4)
t_vedam_dual_port_ram() { local PB=stageB4; g closure --design $P/ttsky26c__tt_um_vedam_dual_port_ram --oracle R4 --controls R3 SD4 R6 D4R1 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 19 nets violate max transition (186 pins, by up to 0.69 ns; weak 1x repair buffers drive 18 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. SD4 leaves 100 slew violations, R3 (R7 plus heuristic diodes) 130, R6 143, D4R1 166 and R1 376, and the density perturbations 148-202; R5 stops with an error in post-CTS timing repair." \
  --oracle-flow-sec 92.0; }

# youweiterrylu (ttsky26b, jackthoene/ttsky-tt_um_NUPlace3), 20 ns: R1, R6 and D4R4 pass; the recipes that leave out 1x
# buffers leave a few slew violations
t_youweiterrylu() { g closure --design $P/ttsky26b__tt_um_youweiterrylu --name closure-jackthoene_nuplace3 --oracle R1 --controls SD4 D4R1 R4 R5 \
  --passing-recipes "R1, R6, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.37 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R6, D4R4")" \
  --oracle-note "$FOUND R1, R6 and D4R4 pass. R5 leaves 2 slew violations, R3, R4 and R7 3 each, D4R1 14 and SD4 22, and the density perturbations 22-32." \
  --oracle-flow-sec 75.0; }

# pump_out (ttsky26c, ericpearson1313/tt_pump_out_chip), 20 ns: the default meets setup by only 1.32 ns and leaves slew
# violations; the recipes that leave out 1x buffers miss setup, and only R6 and D4R4 pass. The design fills 63.3% of the
# core, so its density perturbations are clamped (noise_eff/clampC19)
t_pump_out() { g closure --design $P/ttsky26c__tt_um_pump_out --name closure-ericpearson_pump_out --oracle R6 --controls R1 R7 R4 SD4 \
  --passing-recipes "R6, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 29 nets violate max transition (297 pins, by up to 0.32 ns; weak 1x repair buffers drive 27 of them, logic cells 2), and setup is met by only 1.32 ns" \
  --origin-note 'This comes from the fifth classification round (`research/task_gen/README.md` §1, "Classification round 5"): the starting config meets setup by only 1.32 ns and leaves slew violations, four density perturbations fail too, the library recipes that leave out 1x buffers on AREA 0 synthesis miss setup, and R6 (post-GRT repair without diodes) and D4R4 fix both, so the' \
  --provenance-note "$(prov "R6, D4R4")" \
  --oracle-note "$FOUND R6 and D4R4 pass; R6 meets setup by 0.44 ns. R4 and R7 fix every slew violation but miss setup by 0.72 and 0.37 ns, R3 (R7 plus heuristic diodes) leaves 14 (-0.36 ns) and R5 6 (-0.95 ns); R1 meets setup but leaves 16, D4R1 72 and SD4 144. $(clamp 63.3 60 64 297 65-68 "275-312")" \
  --oracle-flow-sec 100.0; }

# aveliz_vendingmachine (ttsky26d, aveliz1384/VendingMachine_V2), 20 ns (stage-B twin cls5B4)
t_aveliz_vendingmachine() { local PB=stageB4; g closure --design $P/ttsky26d__tt_um_aveliz_vendingmachine --oracle R4 --controls R6 R1 SD4 \
  --passing-recipes "R3, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.13 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7")" \
  --oracle-note "$FOUND R3, R4, R5 and R7 pass. R6 leaves 7 slew violations, R1 14 and SD4 33, and the density perturbations 30-51; D4R1 and D4R4 stop at the 7 GiB memory cap in post-GPL repair, so they are not controls." \
  --oracle-flow-sec 57.0; }

# pwmGen (ttsky26d, bastian112233/tt_pmwGen_GDS_Template), 20 ns (stage-B twin cls5B4): DELAY 4 synthesis alone passes
t_pwmgen() { local PB=stageB4; g closure --design $P/ttsky26d__tt_um_pwmGen --name closure-bastian_pwmgen --oracle SD4 --controls R1 R6 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (11 pins, by 0.03 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, R3, R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 11 slew violations and R1 22, and the density perturbations 11 each." \
  --oracle-flow-sec 40.0; }

# richardvarens_maze (ttsky26d, RichardVarens/tt-vga-maze), 20 ns (stage-B twin cls5B4)
t_richardvarens_maze() { local PB=stageB4; g closure --design $P/ttsky26d__tt_um_richardvarens_maze --oracle R1 --controls SD4 D4R1 R5 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (109 pins, by up to 0.27 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1, R3, R4, R6, R7 and D4R4 pass. R5 leaves 2 slew violations, D4R1 10 and SD4 32, and the density perturbations 76-87." \
  --oracle-flow-sec 78.0; }

# sparkypaz_viterbi (ttsky26d, SparkyPaz/Project_TinyTapeout), 100 ns (stage-B twin cls5B4): the design fills 59.5% of the
# core, so global placement raises n-1 and n-2 to the configured 60%; two perturbations above n+2 (noise_eff/clampC22)
t_sparkypaz_viterbi() { local PB=stageB4; g closure --design $P/ttsky26d__tt_um_sparkypaz_viterbi --oracle R4 --controls R6 D4R4 D4R1 R1 SD4 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 14 nets violate max transition (134 pins, by up to 0.55 ns; weak 1x repair buffers drive 12 of them, logic cells 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. D4R4 leaves 4 slew violations, R6 6, D4R1 14, R1 26, R3 (R7 plus heuristic diodes) 56, R5 61 and SD4 70. The design fills 59.5% of the core, so global placement raises n-1 and n-2 (59% and 58%) to the configured 60% and they place exactly as the starting config does (134 slew violations each); n+1 and n+2 (61% and 62%) leave 112 and 110, and two perturbations above them (63% and 64%, \`research/task_gen/data/classify/noise_eff/\`) 99 and 115." \
  --oracle-flow-sec 197.0; }

# vaishnavipatil5_configurable_cam (ttsky26c, RVCE-ECE/Configurable-Cam-TinyTapeout), 20 ns: only D4R4 passes
t_configurable_cam() { g closure --design $P/ttsky26c__tt_um_vaishnavipatil5_configurable_cam --oracle D4R4 --controls R7 R4 D4R1 SD4 R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (39 pins, by up to 0.20 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R7 leaves 5 slew violations, R4 11, D4R1 22, R5 and R6 23, SD4 33, R1 58 and R3 (R7 plus heuristic diodes) 120, and the density perturbations 52-82." \
  --oracle-flow-sec 78.0; }

# joeycastillo_lcd (ttsky26e, joeycastillo/tt-lcd-driver), 20 ns (stage-B twin cls5B4)
t_joeycastillo_lcd() { local PB=stageB4; g closure --design $P/ttsky26e__tt_um_joeycastillo_lcd --oracle R4 --controls SD4 R3 R6 R1 \
  --passing-recipes "R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.72 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7, D4R1 and D4R4 pass. SD4 leaves 11 slew violations, R3 (R7 plus heuristic diodes) 14, R6 29 and R1 69, and the density perturbations 66-94." \
  --oracle-flow-sec 74.0; }

# Not added: tt09's Nishanth_RISCV (Nishanth2969/TT_RISCV) is a copy of KoushikCSN_RISCV (closure-koushikcsn_riscv,
# batch 8): the same 14 RTL files but for the top module's name, and the same failure (research/task_gen/classify/dup_check.py).
# Not added: tt09's riscv_mini (RickGao/RISC-V-Mini) is the same design again: its top includes alu.v and register.v, which
# are KoushikCSN_RISCV's alu2.v and register2.v, the only files that top uses; the tops differ in comments, and every recipe
# gives the same result.
# Not added: isalopez9_memory_game (ttsky26b; every recipe but SD4 passes): the R1, R4, R6 and D4R1 netlists all fail the
# gate-level screen the same way (seed 1: an X on uo_out at cycle 24 where the reference has 0).
# Not added: ttsky26b's morse_code (IsaiSHL/IEEE_NanoIPN_D3) is a copy of nlanderso_morse_code (closure-nlanderso_morse_code,
# batch 8): the same 4 RTL files but for tt_um_* names. (IsaiSHL/IEEE_NanoIPN_D1, ttsky26b's 8_bit_cpu, was another copy.)
# Not added (no clean control: every recipe passes, SD4 included): cfar_nobuzzer, uart (ttsky25a), rvce_2ff_sync.
# Not added: ttsky26b's theandelope_checkers (TheAndelope/tt_um_theandelope_checkers) is a copy of ttsky26c's urish_rings
# (closure-urish_rings, batch 8): the same project.v but for tt_um_* names, the same hvsync_generator.v but for CRLF line
# endings, the same config, and the same 0.03 ns setup miss. dup_check.py now ignores line endings and flags it as COPY.

TASKS="mroblesh uartmain algofoogle_vga chiranjitpatel_multiplier will_keen_solitaire mng2_2ncos nebula bfd100_logic fibonacci_joaobortolace katomata median_mad gps_daily_trigger gina_env_monitor lukasdragoste_vga_patterns markr_transientshaper yphoenixs_morse sollysle_mac_8bits basic8 bn_lif_evan snn_afib_detector vedam_dual_port_ram youweiterrylu pump_out aveliz_vendingmachine pwmgen richardvarens_maze sparkypaz_viterbi configurable_cam joeycastillo_lcd"
for t in ${@:-$TASKS}; do "t_$t"; done
