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

# adder_accumulator_sathworld (tt09, sathworld/tt09-adder-damir), 20 ns: TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 2 slew violations. Only DELAY synthesis passes
t_adder_accumulator_sathworld() { g closure --design $P/tt09__tt_um_adder_accumulator_sathworld --oracle D4R1 --controls SD4 R1 R6 R4 \
  --passing-recipes "R5, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.16 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R5, D4R1, D4R4")" \
  --oracle-note "$FOUND R5, D4R1 and D4R4 pass. R4 and R7 leave 2 slew violations each, R6 4, R3 (R7 plus heuristic diodes) 8, R1 10 and SD4 20, and the density perturbations 22-25." \
  --oracle-flow-sec 54.0; }

# alf19185_ALU (tt09, alf19185/TT09-ALU), 20 ns: TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves 5 slew
# violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one control
t_alf19185_alu() { g closure --design $P/tt09__tt_um_alf19185_ALU --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (55 pins, by up to 0.10 ns; weak 1x repair buffers drive all 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R1, R3, R4, R6, R7, D4R1 and D4R4 pass. SD4 leaves 11 slew violations and the density perturbations 22-44; R5 stops at the 7 GiB memory cap in post-GPL repair, so it is not a control." \
  --oracle-flow-sec 53.0; }

# alif (tt09, and-rewsmith/tt09-verilog-template-andrewsmith: an adaptive LIF neuron), 20 ns: TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 14 slew violations
t_alif() { g closure --design $P/tt09__tt_um_alif --name closure-andrewsmith_alif --oracle R4 --controls R6 D4R1 R1 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 14 nets violate max transition (152 pins, by up to 0.49 ns; weak 1x repair buffers drive all 14)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. R6 leaves 8 slew violations, D4R1 10, R1 20 and SD4 36, and the density perturbations 109-176." \
  --oracle-flow-sec 73.0; }

# anislam (tt09, alnislam/tt09-ece-110), 20 ns: TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves 6 slew
# violations. R1 passes; SD4 and R5 (which fixes slew but misses setup) are the controls
t_anislam() { g closure --design $P/tt09__tt_um_anislam --oracle R1 --controls SD4 R5 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.04 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R1, R3, R4, R6, R7, D4R1 and D4R4 pass. SD4 leaves 11 slew violations, R5 fixes every one but misses setup by 0.34 ns, and the density perturbations leave 33-66." \
  --oracle-flow-sec 57.0; }

# cdc_test (tt09, FangameEmpire/tt09-CDC-test), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 18 slew violations
t_cdc_test() { local PB=stageB2; g closure --design $P/tt09__tt_um_cdc_test --name closure-fangameempire_cdc_test --oracle R4 --controls R5 D4R1 SD4 R6 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 18 nets violate max transition (195 pins, by up to 0.36 ns; weak 1x repair buffers drive 17 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R7 and D4R4 pass. R5 leaves 6 slew violations, SD4 17, D4R1 36, R1 75 and R6 76, and the density perturbations 195-217." \
  --oracle-flow-sec 74.0; }

# chip4lyfe (tt09, bluemeaniez/tt09-chip4lyfe), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 1 slew violation. SD4 and R1 fail, everything else passes
t_chip4lyfe() { local PB=stageB2; g closure --design $P/tt09__tt_um_chip4lyfe --oracle R6 --controls SD4 R1 \
  --passing-recipes "R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (11 pins, by 0.10 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R6, R7, D4R1 and D4R4 pass. R1 leaves 7 slew violations and SD4 22, and the density perturbations 11 each." \
  --oracle-flow-sec 59.0; }

# delta_liafn (tt09, katrogacheva/tt09-LIAFN-chip-design), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 1 slew violation. DELAY 4 synthesis alone passes
t_delta_liafn() { local PB=stageB2; g closure --design $P/tt09__tt_um_delta_liafn --name closure-katrogacheva_delta_liafn --oracle SD4 --controls R1 R6 \
  --passing-recipes "SD4, R3, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (10 pins, by 0.08 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7")" \
  --oracle-note "$FOUND SD4, R3, R4, R5 and R7 pass. R6 leaves 11 slew violations and R1 22, and the density perturbations 10 each; D4R1 and D4R4 stop at the 7 GiB memory cap in post-GPL repair, so they are not controls." \
  --oracle-flow-sec 68.0; }

# idann (tt09, arheidar/tt09-chip-tapeout-110), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 8 slew violations
t_idann() { local PB=stageB2; g closure --design $P/tt09__tt_um_idann --name closure-arheidar_idann --oracle R4 --controls R6 SD4 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (87 pins, by up to 0.19 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 21 slew violations, SD4 36 and R1 45, and the density perturbations 43-66." \
  --oracle-flow-sec 100.0; }

# kailinsley (tt09, kalinsley/tt09-verilog), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 5 slew violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one control
t_kailinsley() { local PB=stageB2; g closure --design $P/tt09__tt_um_kailinsley --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (53 pins, by up to 0.28 ns; weak 1x repair buffers drive all 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 30 slew violations and the density perturbations 53-65." \
  --oracle-flow-sec 109.0; }

# lif_tk (tt09, kergsy/tt09-ece-210-tk), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 7 slew violations
t_lif_tk() { local PB=stageB2; g closure --design $P/tt09__tt_um_lif_tk --name closure-kergsy_lif_tk --oracle R4 --controls R6 R3 D4R1 SD4 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (74 pins, by up to 0.20 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. R6 leaves 9 slew violations, R3 (R7 plus heuristic diodes) 14, D4R1 22, R5 24, SD4 27 and R1 36, and the density perturbations 74-79." \
  --oracle-flow-sec 94.0; }

# murmann_group (tt09, bmurmann/tt09-decimation_filter), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 7 slew violations. Only DELAY 4 synthesis with repair passes: the recipes that
# leave out 1x buffers on AREA 0 synthesis fix the slew but miss setup
t_murmann_group() { local PB=stageB2; g closure --design $P/tt09__tt_um_murmann_group --name closure-bmurmann_decimation_filter --oracle D4R1 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.17 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. R4, R5, R7 and R3 (R7 plus heuristic diodes) fix every slew violation but miss setup by 1.12, 0.44, 0.80 and 0.62 ns; SD4, R6 and R1 meet setup but leave 20, 22 and 52, and the density perturbations 44-87." \
  --oracle-flow-sec 87.0; }

# favoritohjs_scroller (ttcad25a, FavoritoHJS/tt08-favoritohjs-scroller), 20 ns (stage-B twin cls6B2, stage-C twin cls6C2):
# TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves 4 slew violations
t_favoritohjs_scroller() { local PB=stageB2 PC=stageC2; g closure --design $P/ttcad25a__tt_um_favoritohjs_scroller --oracle R4 --controls SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (43 pins, by up to 0.14 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. SD4 and R6 leave 11 slew violations each and R1 52, and the density perturbations 46-68." \
  --oracle-flow-sec 63.0; }

# nomuwill (tt09, nomuwill/tt_um_nomuwill), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 23 slew violations. The design fills 62.6% of the core, so its density perturbations are clamped
# (noise_eff/clampC20)
t_nomuwill() { local PB=stageB2; g closure --design $P/tt09__tt_um_nomuwill --oracle R4 --controls R6 SD4 R1 \
  --passing-recipes "R3, R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 23 nets violate max transition (247 pins, by up to 0.69 ns; weak 1x repair buffers drive all 23)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7")" \
  --oracle-note "$FOUND R3, R4 and R7 pass. R6 leaves 27 slew violations, SD4 35 and R1 68; in post-GPL repair D4R4 reaches the 7 GiB memory cap, D4R1 is killed (exit 137) partway through repair_design, and R5 stops with an error, so they are not controls. $(clamp 62.6 60 63 247 64-67 "252-319")" \
  --oracle-flow-sec 97.0; }

# jonathan_thing_vga (ttsky25a, JonathanThing/ECE-298A-VGA-Video-Player), 20 ns (stage-B twin cls6B3, stage-C twin cls6C2):
# TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves slew and capacitance violations. Every recipe on
# AREA 0 synthesis without DELAY 1 runs post-GPL repair into the 7 GiB memory cap; the design fills 68.6% of the core, so
# its density perturbations are clamped (noise_eff/clampC21)
t_jonathan_thing_vga() { local PB=stageB3 PC=stageC2; g closure --design $P/ttsky25a__tt_um_jonathan_thing_vga --oracle D4R4 --controls D4R1 SD4 \
  --passing-recipes "R5, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (120 pins, by up to 0.88 ns; weak 1x repair buffers drive 3 of them, logic cells 3), and 1 pin violates max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R5, D4R4")" \
  --oracle-note "$FOUND R5 and D4R4 pass. SD4 leaves 26 slew violations and D4R1 62; R1, R3, R4, R6 and R7 stop at the 7 GiB memory cap in post-GPL repair (OpenROAD's repair_design), so they are not controls. $(clamp 68.6 65 69 120 70-73 "98-132, with the capacitance violation")" \
  --oracle-flow-sec 84.0; }

# systolicLif (tt09, suaislam/tt09-ece110), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 3 slew violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one control
t_systoliclif() { local PB=stageB2; g closure --design $P/tt09__tt_um_systolicLif --name closure-suaislam_systoliclif --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.25 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 10 slew violations and the density perturbations 11-22." \
  --oracle-flow-sec 57.0; }

# mac_spst_tiny (ttsky25a, tapeoutcutm/array_multiplier), 20 ns (stage-B twin cls6B3, stage-C twin cls6C2): TT's metrics
# mark it clean; LibreLane 3.0.17's default flow leaves 10 slew violations
t_mac_spst_tiny() { local PB=stageB3 PC=stageC2; g closure --design $P/ttsky25a__tt_um_mac_spst_tiny --oracle R4 --controls R6 D4R1 R1 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (110 pins, by up to 0.34 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. R6 leaves 8 slew violations, D4R1 14, R1 16 and SD4 29, and the density perturbations 110-132." \
  --oracle-flow-sec 85.0; }

# tobimckellar_top (tt09, Tobi-McKellar/tt09-led-driver), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 1 slew violation. Every recipe but D4R1 passes, so SD4 is the oracle and D4R1 the
# one control
t_tobimckellar_top() { local PB=stageB2; g closure --design $P/tt09__tt_um_tobimckellar_top --name closure-tobimckellar_led_driver --oracle SD4 --controls D4R1 \
  --passing-recipes "SD4, R1, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (11 pins, by 0.05 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R1, R3, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND Every recipe but D4R1 passes; D4R1 leaves 10 slew violations and the density perturbations 11-22." \
  --oracle-flow-sec 43.0; }

# minirisc (ttsky25a, arfanghani/ttsky25a_RAK_verilog_design2), 20 ns (stage-B twin cls6B3, stage-C twin cls6C2): TT's metrics
# mark it clean; LibreLane 3.0.17's default flow leaves 2 slew violations. Every recipe but SD4 passes, so R1 is the oracle
# and SD4 the one control
t_minirisc() { local PB=stageB3 PC=stageC2; g closure --design $P/ttsky25a__tt_um_minirisc --name closure-arfanghani_minirisc --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.26 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 22 slew violations and the density perturbations 11-22." \
  --oracle-flow-sec 58.0; }

# two_lif_stdp (tt09, jhern424/tt09-sebastianhernandez), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 23 slew violations
t_two_lif_stdp() { local PB=stageB2; g closure --design $P/tt09__tt_um_two_lif_stdp --name closure-jhern424_two_lif_stdp --oracle R4 --controls D4R1 SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 23 nets violate max transition (239 pins, by up to 0.33 ns; weak 1x repair buffers drive all 23)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass. D4R1 leaves 5 slew violations, SD4 11, R6 25 and R1 78, and the density perturbations 209-235." \
  --oracle-flow-sec 78.0; }

# flummer_ltc (ttcad25a, flummer/tt-um-flummer-ltc), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 12 slew violations
t_flummer_ltc() { local PB=stageB2; g closure --design $P/ttcad25a__tt_um_flummer_ltc --oracle R6 --controls R1 SD4 R3 R5 \
  --passing-recipes "R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 12 nets violate max transition (127 pins, by up to 0.35 ns; weak 1x repair buffers drive 11 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R6, R7, D4R1 and D4R4 pass. R1 and R3 (R7 plus heuristic diodes) leave 14 slew violations each and SD4 33, R5 fixes the slew but misses setup by 0.11 ns, and the density perturbations leave 72-109." \
  --oracle-flow-sec 76.0; }

# sc_bipolar_qif_neuron (ttsky25a, CL-123-abc/tt_um_sc_bipolar_qif_neuron), 20 ns (stage-B twin cls6B3, stage-C twin cls6C2):
# TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves 2 slew violations
t_sc_bipolar_qif_neuron() { local PB=stageB3 PC=stageC2; g closure --design $P/ttsky25a__tt_um_sc_bipolar_qif_neuron --oracle R1 --controls SD4 D4R1 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.07 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 and D4R1 passes; both leave 11 slew violations, and the density perturbations 11-22." \
  --oracle-flow-sec 76.0; }

# gcd_stephan (ttcad25a, StephanAAU/tt10-verilog), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 8 slew violations
t_gcd_stephan() { local PB=stageB2; g closure --design $P/ttcad25a__tt_um_gcd_stephan --oracle R4 --controls SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (87 pins, by up to 0.38 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. SD4 leaves 7 slew violations, R6 24 and R1 34, and the density perturbations 75-96." \
  --oracle-flow-sec 75.0; }

# huffman_coder (ttcad25a, MarvinBrth/tt10-huffman-coder), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 3 slew violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one
# control
t_huffman_coder() { local PB=stageB2; g closure --design $P/ttcad25a__tt_um_huffman_coder --name closure-marvinbrth_huffman_coder --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.15 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 10 slew violations and the density perturbations 33-44." \
  --oracle-flow-sec 66.0; }

# kentrane_tinyspectrum (ttcad25a, kentrane/tt-tiny_spectrum), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 3 slew violations
t_kentrane_tinyspectrum() { local PB=stageB2; g closure --design $P/ttcad25a__tt_um_kentrane_tinyspectrum --oracle R4 --controls SD4 R6 R1 \
  --passing-recipes "R3, R4, R5, R7, D4R1" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.12 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R1 pass. SD4 and R6 leave 18 slew violations each and R1 36, and the density perturbations 22-44; D4R4 stops at the 7 GiB memory cap in post-GPL repair, so it is not a control." \
  --oracle-flow-sec 84.0; }

# mattvenn_spi_test (ttcad25a, mattvenn/tt10-spi-test), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 3 slew violations. DELAY 4 synthesis alone passes
t_mattvenn_spi_test() { local PB=stageB2; g closure --design $P/ttcad25a__tt_um_mattvenn_spi_test --oracle SD4 --controls R6 R1 D4R1 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.23 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND SD4, R3, R4, R5, R7 and D4R4 pass. R6 leaves 8 slew violations, R1 16 and D4R1 18, and the density perturbations 33-44." \
  --oracle-flow-sec 56.0; }

# Max00Ker_Traffic_Light (ttsky25b, Max00Ker/TinyTapeoutV1), 20 ns (stage-B twin cls6B3, stage-C twin cls6C4): TT's metrics
# mark it clean; LibreLane 3.0.17's default flow leaves 7 slew violations. The design fills 65.9% of the core, so its density
# perturbations are clamped (noise_eff/clampC23)
t_traffic_light() { local PB=stageB3 PC=stageC4; g closure --design $P/ttsky25b__tt_um_Max00Ker_Traffic_Light --name closure-max00ker_traffic_light --oracle R1 --controls R4 R7 D4R4 SD4 D4R1 \
  --passing-recipes "R1, R6" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.24 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R6")" \
  --oracle-note "$FOUND R1 and R6 pass. R4 and R7 leave 4 slew violations each, D4R4 13, R3 (R7 plus heuristic diodes) 16, D4R1 112 and SD4 125; R5 stops with an error in post-CTS timing repair, so it is not a control. $(clamp 65.9 60 66 77 67-70 "77-118")" \
  --oracle-flow-sec 80.0; }

# attention_top (ttsky25b, tarik-ibrahimovic/transformer_attention_engine), 20 ns (stage-B twin cls6B3, stage-C twin cls6C4):
# TT's metrics mark it clean; LibreLane 3.0.17's default flow misses setup and leaves 16 slew violations. Only D4R4 passes.
# The design fills 61.7% of the core, so its density perturbations are clamped (noise_eff/clampC24)
t_attention_top() { local PB=stageB3 PC=stageC4; g closure --design $P/ttsky25b__tt_um_attention_top --name closure-tarik_attention_engine --oracle D4R4 --controls R4 R7 D4R1 R6 SD4 R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup by 0.35 ns (4 register-to-register endpoints), and 16 nets violate max transition (172 pins, by up to 0.38 ns; weak 1x repair buffers drive 14 of them, a logic cell and a hold delay cell 1 each)" \
  --origin-note 'This comes from the sixth classification round (`research/task_gen/README.md` §1, "Classification round 6"): the starting config misses setup by 0.35 ns and leaves slew violations, four density perturbations fail too, the library recipes that leave out 1x buffers on AREA 0 synthesis fix the slew but miss setup, and DELAY 4 synthesis with repair (D4R4) fixes both, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R4, R7 and R3 (R7 plus heuristic diodes) fix every slew violation but miss setup by 0.60, 0.42 and 0.40 ns, and R5 misses it by 2.9 ns with 103 left; D4R1 leaves 14 slew violations, R6 22, SD4 55 and R1 77. $(clamp 61.7 60 62 172 63-66 "165-183 and miss setup by 0.31-0.65 ns")" \
  --oracle-flow-sec 139.0; }

# vga_cbtest (ttcad25a, AniruddhaRanade/TT08_VGA_CBTest), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 23 slew violations
t_vga_cbtest() { local PB=stageB2; g closure --design $P/ttcad25a__tt_um_vga_cbtest --name closure-aniruddharanade_vga_cbtest --oracle R4 --controls SD4 R3 D4R1 R6 R1 \
  --passing-recipes "R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 23 nets violate max transition (244 pins, by up to 0.44 ns; weak 1x repair buffers drive 21 of them, logic cells 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7")" \
  --oracle-note "$FOUND R4, R5 and R7 pass. SD4 leaves 14 slew violations, R3 (R7 plus heuristic diodes) 40, D4R1 44, R6 94 and R1 117, and the density perturbations 244-299; D4R4 stops at the 7 GiB memory cap in post-GPL repair, so it is not a control." \
  --oracle-flow-sec 142.0; }

# axc1271_tinypong (ttsky25b, AxC1271/TinyPong), 20 ns (stage-B twin cls6B3, stage-C twin cls6C4): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 9 slew violations
t_tinypong() { local PB=stageB3 PC=stageC4; g closure --design $P/ttsky25b__tt_um_axc1271_tinypong --oracle R1 --controls SD4 D4R1 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (98 pins, by up to 0.33 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 and D4R1 passes; D4R1 leaves 3 slew violations and SD4 55, and the density perturbations 98-131." \
  --oracle-flow-sec 95.0; }

# snn (ttsky25a, Amonsuzuki/Reward-implemented-Spiking-Neural-Network), 20 ns (stage-B twin cls6B3, stage-C twin cls6C2): TT's
# metrics mark it clean; LibreLane 3.0.17's default flow leaves 10 slew violations. The design fills 62.3% of the core, so its
# density perturbations are clamped (noise_eff/clampC25)
t_snn() { local PB=stageB3 PC=stageC2; g closure --design $P/ttsky25a__tt_um_snn --name closure-amonsuzuki_snn --oracle R4 --controls D4R4 D4R1 SD4 R6 R1 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (104 pins, by up to 0.23 ns; weak 1x repair buffers drive 9 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. D4R4 leaves 2 slew violations, D4R1 14, SD4 20, R6 58, R1 151 and R3 (R7 plus heuristic diodes) 173; R5 runs into the 60-minute cap, so it is not a control. $(clamp 62.3 60 63 104 64-67 "94-103")" \
  --oracle-flow-sec 464.0; }


# 10_vga_crossyroad (ttsky25a, mchen26/tt10-vga-crossyroad), 40 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 11 slew violations. The design fills 71.4% of the core, so its density
# perturbations are clamped (noise_eff/clampC26)
t_crossyroad() { local PB=stageB2; g closure --design $P/ttsky25a__tt_um_10_vga_crossyroad --name closure-mchen26_vga_crossyroad --oracle R4 --controls R3 R6 SD4 D4R1 R1 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (114 pins, by up to 0.23 ns; weak 1x repair buffers drive 10 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. R3 (R7 plus heuristic diodes) leaves 28 slew violations, R6 61, SD4 65, D4R1 84 and R1 118; D4R4 stops with an error in global placement and R5 in clock tree synthesis, so they are not controls. $(clamp 71.4 66 72 114 73-76 "64-96")" \
  --oracle-flow-sec 153.0; }

# alu_4bit_wrapper (ttsky25a, emryscharcool/ttsky25a-alu-4bit), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 6 slew violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one
# control
t_alu_4bit_wrapper() { local PB=stageB2; g closure --design $P/ttsky25a__tt_um_alu_4bit_wrapper --name closure-emryscharcool_alu_4bit --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.32 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 10 slew violations and the density perturbations 77 each." \
  --oracle-flow-sec 49.0; }

# dip_switch_game_TobiasPfaffeneder (ttsky25b, TobiasPfaffeneder/tt-sky25b-can-you-count-binary-game), 1 ms (its info.yaml asks
# for 1 kHz; stage-B twin cls6B3, stage-C twin cls6C4): TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves
# 3 slew violations
t_dip_switch_game() { local PB=stageB3 PC=stageC4; g closure --design $P/ttsky25b__tt_um_dip_switch_game_TobiasPfaffeneder --name closure-tobiaspfaffeneder_dip_switch_game --oracle R4 --controls R5 SD4 R6 R1 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.21 ns; weak 1x repair buffers drive all 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R7, D4R1 and D4R4 pass. R5 leaves 2 slew violations, SD4 10, R6 11 and R1 22, and the density perturbations 22-44." \
  --oracle-flow-sec 80.0; }

# cache_controller (ttsky25a, stephen3011g/cacheMemoryController), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 8 slew violations. DELAY 4 synthesis alone passes
t_cache_controller() { local PB=stageB2; g closure --design $P/ttsky25a__tt_um_cache_controller --name closure-stephen3011g_cache_controller --oracle SD4 --controls R6 R1 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (77 pins, by up to 0.17 ns; weak 1x repair buffers drive 4 of them, logic cells 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, R3, R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 30 slew violations and R1 43, and the density perturbations 60-77." \
  --oracle-flow-sec 62.0; }

# chrishtet_LIF (ttsky25a, ChrisHtet/tt_um_chrishtet_LIF), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 5 slew violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one control
t_chrishtet_lif() { local PB=stageB2; g closure --design $P/ttsky25a__tt_um_chrishtet_LIF --name closure-chrishtet_lif --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (55 pins, by up to 0.44 ns; weak 1x repair buffers drive all 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 18 slew violations and the density perturbations 44-66." \
  --oracle-flow-sec 45.0; }

# four_bit_cpu_top_level (ttsky25b, MaxZGit/Custom-4Bit-CPU), 20 ns (stage-B twin cls6B3, stage-C twin cls6C4): TT's metrics
# mark it clean; LibreLane 3.0.17's default flow leaves 7 slew violations
t_four_bit_cpu() { local PB=stageB3 PC=stageC4; g closure --design $P/ttsky25b__tt_um_four_bit_cpu_top_level --name closure-maxzgit_four_bit_cpu --oracle R4 --controls D4R4 R3 D4R1 SD4 R6 R1 \
  --passing-recipes "R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.60 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7")" \
  --oracle-note "$FOUND R4, R5 and R7 pass. D4R4 leaves 6 slew violations, R3 (R7 plus heuristic diodes) 14, D4R1 16, SD4 61, R6 64 and R1 156, and the density perturbations 50-112." \
  --oracle-flow-sec 71.0; }

# dteal_awg (ttsky25a, dteal/ttsky-awg), 20 ns (stage-B twin cls6B2): TT's metrics mark it clean; LibreLane 3.0.17's default
# flow leaves 13 slew violations. R7 (R4 plus post-GRT timing repair) and D4R4 pass; R4 leaves 6
t_dteal_awg() { local PB=stageB2; g closure --design $P/ttsky25a__tt_um_dteal_awg --oracle R7 --controls R4 SD4 D4R1 R6 R3 R1 \
  --passing-recipes "R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (130 pins, by up to 0.49 ns; weak 1x repair buffers drive all 13)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R7, D4R4")" \
  --oracle-note "$FOUND R7 and D4R4 pass. R4 leaves 6 slew violations, SD4 11, D4R1 and R6 36, R3 (R7 plus heuristic diodes) 90 and R1 119, and R5 misses setup by 0.74 ns with 62 left; the density perturbations leave 132-183." \
  --oracle-flow-sec 105.0; }

# snn_core (ttsky25a, tapeoutcutm/lif-neuron-accelerator), 20 ns (stage-B twin cls6B3): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 2 slew violations. Every recipe but SD4 passes, so R1 is the oracle and SD4 the one
# control
t_snn_core() { local PB=stageB3; g closure --design $P/ttsky25a__tt_um_snn_core --name closure-tapeoutcutm_lif_neuron_accelerator --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.06 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every recipe but SD4 passes; SD4 leaves 11 slew violations and the density perturbations 11-22." \
  --oracle-flow-sec 57.0; }

# stochastic_addmultiply_CL123abc (ttsky25a, CL-123-abc/tt_um_stochastic_addmultiply_CL123abc), 20 ns (stage-B twin cls6B3):
# TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves 7 slew violations. DELAY 4 synthesis alone passes
t_stochastic_addmultiply() { local PB=stageB3; g closure --design $P/ttsky25a__tt_um_stochastic_addmultiply_CL123abc --name closure-cl123abc_stochastic_addmultiply --oracle SD4 --controls R5 R6 R1 \
  --passing-recipes "SD4, R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (74 pins, by up to 0.21 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, R3, R4, R7, D4R1 and D4R4 pass. R5 leaves 3 slew violations, R6 20 and R1 54, and the density perturbations 81-112." \
  --oracle-flow-sec 72.0; }

# morse_w_serial (ttsky25b, KerCrafter/morse_code_tto), 20 ns (stage-B twin cls6B3): TT's metrics mark it clean; LibreLane
# 3.0.17's default flow leaves 10 slew violations
t_morse_w_serial() { local PB=stageB3; g closure --design $P/ttsky25b__tt_um_morse_w_serial --name closure-kercrafter_morse_w_serial --oracle R4 --controls R5 D4R1 SD4 R6 R1 R3 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (93 pins, by up to 0.26 ns; weak 1x repair buffers drive 6 of them, logic cells 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. R5 leaves 8 slew violations, D4R1 34, SD4 41, R6 58, R1 72 and R3 (R7 plus heuristic diodes) 82, and the density perturbations 105-153." \
  --oracle-flow-sec 70.0; }

# pantelis300_nco (ttsky25b, pantelis300/tt_um_pantelis300_nco), 20 ns (stage-B twin cls6B3): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow misses setup and leaves 5 slew violations. Only D4R4 passes
t_pantelis300_nco() { local PB=stageB3; g closure --design $P/ttsky25b__tt_um_pantelis300_nco --oracle D4R4 --controls R6 R1 R7 R3 R4 R5 SD4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup by 0.25 ns (3 register-to-register endpoints), and 5 nets violate max transition (55 pins, by up to 0.15 ns; weak 1x repair buffers drive all 5)" \
  --origin-note 'This comes from the sixth classification round (`research/task_gen/README.md` §1, "Classification round 6"): the starting config misses setup by 0.25 ns and leaves slew violations, four density perturbations fail too, every repair recipe on AREA 0 synthesis fixes the slew but misses setup, and DELAY 4 synthesis with repair (D4R4) fixes both, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R6, R1, R7, R3 (R7 plus heuristic diodes), R4 and R5 fix every slew violation but miss setup by 0.17, 0.18, 0.26, 0.27, 0.67 and 1.30 ns; SD4 meets setup but leaves 33 slew violations, and the density perturbations leave 44-55 and miss setup by 0.19-0.72 ns. D4R1 stops at the 7 GiB memory cap in post-GPL repair, so it is not a control." \
  --oracle-flow-sec 128.0; }

# rebeccargb_arrow_board (ttsky25b, RebeccaRGB/tt-arrowboard), 20 ns (stage-B twin cls6B3): TT's metrics mark it clean;
# LibreLane 3.0.17's default flow leaves 3 slew violations. DELAY 4 synthesis alone passes
t_rebeccargb_arrow_board() { local PB=stageB3; g closure --design $P/ttsky25b__tt_um_rebeccargb_arrow_board --name closure-rebeccargb_arrow_board --oracle SD4 --controls R6 R1 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (25 pins, by up to 0.06 ns; weak 1x repair buffers drive 2 of them, a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4, R3, R4, R5, R7, D4R1 and D4R4 pass. R6 and R1 leave 11 slew violations each, and the density perturbations 3-25." \
  --oracle-flow-sec 46.0; }

# yorimichi_kittscanner (ttsky25b, yorimichiykhm/ttsky-um_yorimichi_kittscanner), 20 ns (stage-B twin cls6B3): TT's metrics mark
# it clean; LibreLane 3.0.17's default flow leaves 8 slew violations
t_yorimichi_kittscanner() { local PB=stageB3; g closure --design $P/ttsky25b__tt_um_yorimichi_kittscanner --oracle R4 --controls D4R4 R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (88 pins, by up to 0.43 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7")" \
  --oracle-note "$FOUND R3, R4, R5 and R7 pass. D4R4, R1 and R6 leave 10 slew violations each, SD4 43 and D4R1 54, and the density perturbations 84-106." \
  --oracle-flow-sec 100.0; }

# richad (ttsky26a, OutrageousAd608/ECE298A), 20 ns (stage-B twin cls6B3): TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 6 slew violations. DELAY 4 synthesis alone passes
t_richad() { local PB=stageB3; g closure --design $P/ttsky26a__tt_um_richad --name closure-outrageousad608_richad --oracle SD4 --controls R6 R1 R3 D4R1 \
  --passing-recipes "SD4, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (65 pins, by up to 0.18 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND SD4, R4, R5, R7 and D4R4 pass. R6 leaves 6 slew violations, R1 12, R3 (R7 plus heuristic diodes) 14 and D4R1 14, and the density perturbations 55-66." \
  --oracle-flow-sec 68.0; }

# amarjay (ttsky26b, amar-jay/ttsky26b-mini-cpu), 20 ns (stage-B twin cls6B3): TT's metrics mark it clean; LibreLane 3.0.17's
# default flow leaves 2 slew violations. SD4 and R1 fail, so R6 (R1 without diodes) is the oracle
t_amarjay() { local PB=stageB3; g closure --design $P/ttsky26b__tt_um_amarjay --name closure-amarjay_mini_cpu --oracle R6 --controls R1 SD4 \
  --passing-recipes "R6, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (21 pins, by up to 0.04 ns; a logic cell drives one, a weak 1x repair buffer the other)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R6, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R6, R3, R4, R5, R7, D4R1 and D4R4 pass. R1 (R6 plus heuristic diodes) leaves 11 slew violations and SD4 30, and the density perturbations 10-21." \
  --oracle-flow-sec 82.0; }

# sienahlee (ttsky26b, sienahlee/ex4-ttsky-verilog-template: a small neural network, tiny_nn), 20 ns (stage-B twin cls6B3):
# TT's metrics mark it clean; LibreLane 3.0.17's default flow leaves 2 slew violations. SD4 and R1 fail, so R6 (R1 without
# diodes) is the oracle
t_sienahlee() { local PB=stageB3; g closure --design $P/ttsky26b__tt_um_sienahlee --name closure-sienahlee_tiny_nn --oracle R6 --controls R1 SD4 \
  --passing-recipes "R6, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.18 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R6, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R6, R3, R4, R5, R7, D4R1 and D4R4 pass. R1 (R6 plus heuristic diodes) and SD4 leave 22 slew violations each, and the density perturbations 22-33." \
  --oracle-flow-sec 63.0; }

# Not added (no clean control: every recipe passes, SD4 included): dpmunit, cellular_alchemist, lif1, lrc_stevej, senolgulgonul,
# marxkar_jtag, mattvenn_rgb_mixer, zedulo_spitest1, b2nch_DreiMann_top,
# classic_vga_clock.
# Not added (no failing recipe, and n+2 passes): MAC_Accelerator_OnSachinSharma. (Every recipe and n-1..n+2 pass): atomNPU.
# Not added: ttsky25a's murmann_group (andreamurillomtz/tt09-decimation_filter) is tt09's (closure-bmurmann_decimation_filter)
# but for its copyright comment.
# Not added (noise: n-1 and n-2 pass): A_6_array_multiplier.
# Not added (noise: n+2 and n-1 pass): flyingfish800.
# Not added: uart_mvm_sys (tt09, SkillSurf/tt09-matmul-system) is a copy of closure-uart_mvm (all 7 RTL files).
# Not added: strasti (ttsky25b, StrasTi/8-Bit-ALU) is a copy of closure-strasti (all 12 RTL files; that task's design came from
# another repo, Arshiasana/arsc12).
# Not added: myprocessor (ttsky25a): the R1, R4 and D4R1 netlists all fail the gate-level screen the same way (3,991 output
# bit-cycles X where the reference is 0 or 1).
# Not added: monishvr_fifo (ttcad25a): its reset is active while rst_n is high, so after the harness's reset the FIFO stays
# in reset and its 4 data outputs (uo_out[5:2]) are X in every cycle (16.7% of the output bit-cycles); uo_out cannot be checked
# at gate level.
# Not added: chrimenz_tinyturing (ttsky25b): the R4 netlist fails the gate-level screen (about 2,900 mismatches); the RTL leaves
# about 28,000 output bit-cycles X (29%).
# Not added: flappy_vga_cutout1 (ttsky25b): the R4 netlist fails the gate-level screen (245 mismatches); the RTL leaves 12,784
# output bit-cycles X (13%).
# Not added: bmellor_lightsout (ttsky25b, 1 ms): the R4 netlist passed the gate-level screen (3 seeds, no mismatch), but in
# validation the oracle's netlist failed the grader's gate-level check with the task's hidden seed (2,661 mismatches from cycle
# 1339; with 11 screen seeds, 1 fails). The grader's miter changes the inputs on the falling clock edge, the edge on which this
# RTL samples its buttons, so RTL and gate-level simulation can sample different values; a button acts only when its
# 16-sample shift register reads 0x7FFF, so the difference shows only on some input sequences.
# Not added: tommythorn_workshop (tt09): the SD4, R4 and D4R1 netlists all fail the gate-level screen the same way (3,991 output
# bit-cycles X where the reference is 0 or 1).
# Not added: markgarnold_pdp8 (ttsky25a): SD4 passes, and every other recipe either passes or stops at the 7 GiB memory cap, so
# there is no clean control.
# Not added: rejunity_e2m0_x_i8_matmul (tt09): its RTL instantiates sky130_fd_sc_hd__dlygate4sd3_1 cells, so the grader's RTL
# reference simulation cannot elaborate it. kishorenetheti_tt16_mips (ttsky25a): the R7, D4R1 and D4R4 netlists all fail the
# gate-level screen the same way (X on uo_out from cycle 14 where the reference has 0x36).

TASKS="crispy_vga sea_battle adder_accumulator_sathworld alf19185_alu alif anislam cdc_test chip4lyfe delta_liafn idann kailinsley lif_tk murmann_group favoritohjs_scroller nomuwill jonathan_thing_vga systoliclif mac_spst_tiny tobimckellar_top minirisc two_lif_stdp flummer_ltc sc_bipolar_qif_neuron gcd_stephan huffman_coder kentrane_tinyspectrum mattvenn_spi_test traffic_light attention_top vga_cbtest tinypong snn crossyroad alu_4bit_wrapper dip_switch_game cache_controller chrishtet_lif four_bit_cpu dteal_awg snn_core stochastic_addmultiply morse_w_serial pantelis300_nco rebeccargb_arrow_board yorimichi_kittscanner richad amarjay sienahlee"
for t in ${@:-$TASKS}; do "t_$t"; done
