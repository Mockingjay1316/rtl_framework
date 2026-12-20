#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 6: closure tasks from the second classification round,
# research/task_gen/classify/round2.py). 211 TT designs that TT's own metrics mark dirty ran the default flow at
# their TT clock (stage A); the ones that complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where
# a stage-B recipe passes ran R3, R5, SD4, D4R1, R6, R7 and four density perturbations of the starting config
# (stage C). A design whose density perturbations all fail and where R4 passes is "tool-limited" as in batch 1;
# the controls are the recipes that fail. Records: research/task_gen/data/classify/cls2/. SRC = where the
# research outputs were produced.
# usage: build_batch6.sh [task ...]   (tasks: skyking uart_mvm customalu voting top_axis_uart cpu8 alu_bns d_monteiro
# dff_mem purdue_uart rule30_vga bcr ps2_decoder haydenevans play_tune morse_keyer tc503 sai222777 felixzhou rh_bf
# adc3542 rsa_simple ucl_display bb5 bit_clock minsky prism motor_ctrl vga_project ttsky26a_demo william_pll
# kripto opensilicon dot4 arc_angel_alu tinyscope32 prog audio_chip strasti tinydma lfsr_prng alu_7bits
# digit_serial_divider alu8_serial pro_clk hardware_utf8 securekey poket_animal fedmodel rtfce ipv4_filter cpu4
# siameee_alu logic_lock configurable_pwm mcap_rx_uart uart_crc_cmd cpu8b;
# default all). PB=stageB2 points prov() at the overflow stage-B file for designs that ran there. Re-running regenerates a
# task with a new hidden seed, so name only the tasks to (re)build.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_scan
D=research/task_gen/data/classify/cls2
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
ORIGIN='This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the design meets setup with room to spare at its TT clock, four density perturbations of the starting config fail the same way, and a known recipe fixes it, so the'
prov() { echo "- Classification round 2: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 211 designs; \`${PB:-stageB}_flows.jsonl\`: R1, R4, D4R4; \`stageC_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
depr() { echo "The starting config sets the deprecated OpenLane 1 variable \`PL_TARGET_DENSITY\` ($1); LibreLane translates it and lets it override \`PL_TARGET_DENSITY_PCT\`, so the density perturbations moved that variable."; }

# NicklausThompson_SkyKing, 20 ns
t_skyking() { g closure --design $P/tt08__tt_um_NicklausThompson_SkyKing --oracle R4 --controls R1 R6 SD4 R5 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 18 nets violate max transition (191 pins, by up to 0.52 ns; weak 1x repair buffers drive them, one net also carries inserted antenna diodes)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4" "$(depr 0.6)")" \
  --oracle-note "It was found by the second classification round, which ran the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4 on this design. R3, R4, R7, D4R1 and D4R4 pass; R4's setup slack is +0.22 ns (D4R1 and D4R4 keep +6.2 to +6.5 ns). R1 leaves 109 slew violations, R6 87, SD4 42 and R5 6." \
  --oracle-flow-sec 85.2; }

# uart_mvm, 20 ns
t_uart_mvm() { g closure --design $P/tt09__tt_um_uart_mvm --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (88 pins, by up to 0.24 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4" "$(depr 0.6)")" \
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
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4 passes (setup +11.27 ns), as do R5, R7 and D4R4. R4 leaves 4 slew violations (R7, which adds post-GRT resizer timing back, removes them), R6 13, D4R1 18, R1 60 and R3 150 plus an antenna violation; the density perturbations leave 21-28. n-2 falls below the design's utilization (59.0%), where global placement raises its target to 59% and places as n-1 does (GPL-0302); n+3 and n+4 (\`research/task_gen/data/classify/noise_eff/\`) leave 11 and 18 slew violations." \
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

# dff_mem, 20 ns: R1's heuristic diodes load the repaired nets again; R1 without them (R6) passes
t_dff_mem() { g closure --design $P/tt09__tt_um_dff_mem --oracle R6 --controls R1 R3 SD4 D4R1 \
  --passing-recipes "R6, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 20 nets violate max transition (196 pins, by up to 0.20 ns; weak 1x repair buffers drive 10 of them and logic cells 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R6, R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R6 (R1 without heuristic diodes) passes, as do R4, R7 and D4R4; every passing recipe leaves the heuristic diodes out. R1 leaves 14 slew violations, R3 88, D4R1 86 and SD4 118; R5 misses setup (-0.63 ns), and the density perturbations leave 196-232 slew violations." \
  --oracle-flow-sec 86.6; }

# purdue_socet_uart, 20 ns: only DELAY 4 synthesis together with the repair-last recipe passes
t_purdue_uart() { g closure --design $P/tt09__tt_um_purdue_socet_uart --oracle D4R4 --controls SD4 D4R1 R7 R4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes with +0.26 ns of setup slack, but 23 nets violate max transition (247 pins, by up to 0.48 ns; weak 1x repair buffers drive them)" \
  --origin-note 'This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the starting config leaves slew violations with little setup slack, four density perturbations fail, and of the library recipes only one combination fixes it, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes (setup +8.23 ns). Either half alone fails: SD4 leaves 6 slew violations and D4R1 10, while the repair recipes on AREA 0 synthesis trade the slew violations for setup (R3 and R7 -0.03 ns, R5 -0.49 ns, R4 -0.73 ns) or keep them (R1 94, R6 57). The density perturbations leave 203-254 slew violations." \
  --oracle-flow-sec 103.8; }

# rule30_vga, 40 ns: an easy one; DELAY 4 synthesis alone passes, and so do most repair recipes
t_rule30_vga() { g closure --design $P/ttsky26b__tt_um_rule30_vga --oracle SD4 --controls R3 R5 \
  --passing-recipes "SD4, R1, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (69 pins, by up to 0.22 ns; weak 1x repair buffers drive 6 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R1, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Most recipes pass: SD4, R1, R4, R6, R7, D4R1 and D4R4 (setup stays above +19 ns). R3 leaves 14 slew violations and R5 2, and the density perturbations 44-69, so the task is easy but not noise." \
  --oracle-flow-sec 61.5; }

# scisneros29_BCR, 20 ns: one slew net at the start; only the recipes without heuristic diodes and with the 1x-buffer exclusion pass
t_bcr() { g closure --design $P/ttsky26b__tt_um_scisneros29_BCR --oracle R4 --controls R1 R3 R6 SD4 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (10 pins, by up to 0.07 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R5, R7 and D4R4 pass: the recipes that exclude the 1x buffers and leave out heuristic diodes. Each recipe with only one of the two fails, and so do the others: R3 (exclusion, diodes) leaves 28 slew violations, R6 (no diodes, no exclusion) 9, R1 72, D4R1 52 and SD4 37. The density perturbations leave 21-53." \
  --oracle-flow-sec 55.5; }

# rejunity_vga_logo (dropped): only D4R4 passes timing, but every DELAY 4 netlist fails the gate-level check
# (the oracle's: 3,189 of 95,784 checked output bits differ from the RTL, which drives no X), so there is no oracle.

# benpayne_ps2_decoder, 20 ns: an easy one; DELAY 4 synthesis alone passes, and so do the repair recipes except R1
t_ps2_decoder() { g closure --design $P/ttcad25a__tt_um_benpayne_ps2_decoder --oracle SD4 --controls R1 D4R1 \
  --passing-recipes "SD4, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (33 pins, by up to 0.31 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R6, R7, D4R4" "$(depr 0.6)")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Most recipes pass: SD4, R3, R4, R5, R6, R7 and D4R4. R1 and D4R1 (the two with heuristic diodes and without the 1x-buffer exclusion) leave 22 slew violations each, and the density perturbations 33-65, so the task is easy but not noise." \
  --oracle-flow-sec 47.9; }

# haydenevans_top, 20 ns: DELAY 4 synthesis plus a repair recipe; either alone fails
t_haydenevans() { g closure --design $P/ttsky26c__tt_um_haydenevans_top --oracle D4R1 --controls SD4 R1 R6 R7 R4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes with +1.57 ns of setup slack, but 26 nets violate max transition (279 pins, by up to 0.39 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. D4R1 and D4R4 pass (setup +4.58 and +3.84 ns). SD4 alone leaves 122 slew violations. On AREA 0 synthesis, R1 and R6 leave 76 and 27, while the recipes that exclude 1x buffers trade them for setup (R3 -0.21 ns, R7 -0.25 ns, R4 -0.75 ns); R5 did not finish in 30 minutes. The density perturbations leave 219-260 slew violations. n-2 falls below the design's utilization (58.4%), where global placement raises its target to 59% and places as n-1 does (GPL-0302); n+3 and n+4 (\`research/task_gen/data/classify/noise_eff/\`) leave 238 and 237 slew violations." \
  --oracle-flow-sec 109.3; }

# meriac_play_tune, 20 ns: DELAY 4 synthesis alone passes with ~10 ns of slack; the repair recipes pass only by 0.01-0.15 ns
t_play_tune() { g closure --design $P/ttcad25a__tt_um_meriac_play_tune --oracle SD4 --controls D4R4 R1 R6 R3 \
  --passing-recipes "SD4, D4R1, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 18 nets violate max transition (194 pins, by up to 0.36 ns; weak 1x repair buffers drive 17 of them and a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, D4R1, R4, R5, R7" "$(depr 0.6)")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4 passes with +9.92 ns of setup slack, and so does D4R1. On AREA 0 synthesis the recipes that exclude 1x buffers barely meet setup (R7 +0.15 ns, R4 +0.02 ns, R5 +0.01 ns) or miss it (R3 -0.10 ns), and R1 and R6 leave 11 slew violations. D4R4 leaves 5, and the density perturbations 172-210." \
  --oracle-flow-sec 68.7; }

# betz_morse_keyer, 75 ns: the 1x-buffer exclusion is what fixes it; DELAY 4 synthesis does not
t_morse_keyer() { g closure --design $P/ttsky25a__tt_um_betz_morse_keyer --oracle R4 --controls R1 R6 SD4 D4R4 \
  --passing-recipes "R3, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (76 pins, by up to 0.16 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7" "$(depr 0.6)")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. The four recipes on AREA 0 synthesis that exclude 1x buffers pass (R3, R4, R5, R7). R1 leaves 43 slew violations, R6 11, SD4 33 and even D4R4 5; D4R1 stops with a flow error. The density perturbations leave 48-93." \
  --oracle-flow-sec 89.9; }

# tc503_countdown_timer, 20 ns
t_tc503() { g closure --design $P/ttsky25a__tt_um_tc503_countdown_timer --oracle R4 --controls R1 R6 SD4 D4R1 R5 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.35 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R7 and D4R4 pass. R1 leaves 57 slew violations, R6 18, SD4 11, D4R1 22 and R5 8; the density perturbations leave 77-88. The design fills 60.2% of the core, more than its configured 60% placement density, so global placement raises the target to 61% (GPL-0302): n-2, n-1 and n+1 place exactly as the starting config does; n+3, n+4 and n+5 (\`research/task_gen/data/classify/noise_eff/\`) leave 119, 98 and 95 slew violations." \
  --oracle-flow-sec 112.0; }

# Sai222777, 20 ns: R3 fails where R4 passes (what R3 adds after the last repair loads the nets again)
t_sai222777() { g closure --design $P/ttsky25b__tt_um_Sai222777 --oracle R4 --controls R3 R1 R6 SD4 D4R1 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 26 nets violate max transition (275 pins, by up to 0.33 ns; weak 1x repair buffers drive 25 of them and a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R7 and D4R4 pass: each excludes 1x buffers and leaves out heuristic diodes. R3, which excludes 1x buffers but keeps the diodes, leaves 96 slew violations; R1 leaves 172, R6 83, SD4 55 and D4R1 44, and the density perturbations 221-267. R5 stops in detailed placement (DPL-0036)." \
  --oracle-flow-sec 168.7; }

# felixzhou_spi_slave_ctrl, 20 ns: one slew net; the plain repair recipe passes, the 1x-buffer exclusion with diodes does not
t_felixzhou() { g closure --design $P/ttsky25b__tt_um_felixzhou_spi_slave_ctrl --oracle R1 --controls R3 SD4 D4R1 \
  --passing-recipes "R1, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by up to 0.10 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R4, R5, R6, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Most repair recipes pass: R1, R4, R5, R6, R7 and D4R4. R3 leaves 28 slew violations, SD4 11 and D4R1 14, and the density perturbations 11-22." \
  --oracle-flow-sec 110.0; }

# rh_bf_top, 20 ns
t_rh_bf() { g closure --design $P/ttsky25b__tt_um_rh_bf_top --oracle R4 --controls R3 R1 R6 SD4 D4R1 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (84 pins, by up to 0.47 ns; weak 1x repair buffers drive 6 of them and logic cells 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R7 and D4R4 pass: each excludes 1x buffers and leaves out heuristic diodes. R3 leaves 14 slew violations, R1 24, R6 15, SD4 51, D4R1 14 and R5 31; the density perturbations leave 75-96." \
  --oracle-flow-sec 109.9; }

# The next five ran stage B in the overflow dir (stageB2_flows.jsonl).

# barrylee911_adc3542_ddr, 12.5 ns: misses setup too; only DELAY 4 synthesis with the repair-last recipe passes, and every
# repair recipe on AREA 0 synthesis stops in post-placement repair (the 8 GB cap)
t_adc3542() { local PB=stageB2; g closure --design $P/ttsky26d__tt_um_barrylee911_adc3542_ddr --oracle D4R4 --controls SD4 D4R1 R5 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup (worst -0.89 ns, 75 violating endpoints, register to register), and 123 nets violate max transition (1,229 pins, by up to 1.27 ns; weak 1x repair buffers drive them) and 20 pins max capacitance" \
  --origin-note 'This comes from the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the starting config misses setup and leaves slew and capacitance violations, four density perturbations fail too, and of the library recipes only one combination fixes it, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes (setup +0.63 ns, 460 s). SD4 and D4R1 meet setup but leave 431 and 40 slew violations; R5 misses setup (-0.81 ns). R1, R3, R4, R6 and R7 stop in post-placement design repair (OpenROAD's RepairDesignPostGPL under the 8 GB cap). The density perturbations miss setup and leave 1,194-1,289 slew violations." \
  --oracle-flow-sec 460.2; }

# rsa_simple, 20 ns
t_rsa_simple() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_rsa_simple --oracle R4 --controls R1 R6 SD4 R5 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.21 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R7, D4R1 and D4R4 pass. R1 leaves 38 slew violations, R6 11, SD4 22 and R5 3; the density perturbations leave 55-97." \
  --oracle-flow-sec 81.0; }

# ucl_display, 20 ns: an easy one; every recipe but R1 passes
t_ucl_display() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_ucl_display --oracle SD4 --controls R1 \
  --passing-recipes "SD4, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (32 pins, by up to 0.13 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every library recipe but R1 passes (R1 leaves 14 slew violations); the density perturbations leave 32-85, so the task is easy but not noise." \
  --oracle-flow-sec 46.7; }

# chickenwhisperer_bb5, 20 ns: DELAY 4 synthesis alone passes, but DELAY 4 with a repair recipe runs out of memory
t_bb5() { local PB=stageB2; g closure --design $P/ttsky26d__tt_um_chickenwhisperer_bb5 --oracle SD4 --controls R1 R6 R5 \
  --passing-recipes "SD4, R3, R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.41 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R7")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4, R3, R4 and R7 pass. R1 and R6 leave 22 slew violations each and R5 misses setup (-0.21 ns); D4R1 and D4R4 stop in post-placement design repair (the 8 GB cap). The density perturbations leave 88 each." \
  --oracle-flow-sec 42.2; }

# chiuhanhui_bit_clock, 20 ns: one slew net at the start
t_bit_clock() { local PB=stageB2; g closure --design $P/ttsky26d__tt_um_chiuhanhui_bit_clock --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by up to 0.15 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R5, R7, D4R1 and D4R4 pass. R1 leaves 25 slew violations, R6 18 and SD4 22; the density perturbations leave 11-33." \
  --oracle-flow-sec 70.2; }

# jadonk_boris_minsky, 40 ns (overflow stage B): only the AREA 0 recipes that exclude 1x buffers pass
t_minsky() { local PB=stageB2; g closure --design $P/ttsky26d__tt_um_jadonk_boris_minsky --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 44 nets violate max transition (457 pins, by up to 0.50 ns; weak 1x repair buffers drive 37 of them and logic cells 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4 and R7 pass. R1 and R6 leave 32 slew violations each and SD4 148; R5 fails in detailed placement (DPL-0036), D4R1 and D4R4 stop in post-placement design repair (the 8 GB cap), and the density perturbations leave 335-385." \
  --oracle-flow-sec 124.2; }

# johnzzhang_prism, 39.7 ns (overflow stage B): DELAY 4 synthesis overflows the tile, so only AREA 0 recipes can work
t_prism() { local PB=stageB2; g closure --design $P/ttsky26d__tt_um_johnzzhang_prism --oracle R4 --controls R1 R3 R6 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 25 nets violate max transition (267 pins, by up to 0.40 ns; weak 1x repair buffers drive 24 of them and a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4 and R7 pass: they exclude 1x buffers and leave out heuristic diodes. R3 leaves 26 slew violations, R1 70 and R6 39; R5 fails in detailed placement (DPL-0036). DELAY 4 synthesis does not fit the tile at the starting density (global placement: utilization 100.9%), so SD4, D4R1 and D4R4 stop there. The density perturbations leave 277-308." \
  --oracle-flow-sec 136.6; }

# lmdp0411_motor_ctrl, 20 ns (overflow stage B): only R4 and R7 pass; DELAY 4 synthesis fails in detailed placement or
# does not finish in 30 minutes
t_motor_ctrl() { local PB=stageB2; g closure --design $P/ttsky26d__tt_um_lmdp0411_motor_ctrl --oracle R4 --controls R1 R3 R6 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 31 nets violate max transition (324 pins, by up to 0.38 ns; weak 1x repair buffers drive 29 of them and logic cells 2)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4 and R7 pass: they exclude 1x buffers and leave out heuristic diodes. R3 leaves 60 slew violations (and only +1.01 ns of setup slack), R1 123 and R6 48. R5 stops in post-placement design repair (the 8 GB cap); D4R1 and D4R4 fail in detailed placement (DPL-0036) and SD4 did not finish in 30 minutes. The density perturbations leave 324 each. The design fills 74.3% of the core, more than its configured 60% placement density, so global placement raises the target to 75% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does; four perturbations above that target (76-79%, \`research/task_gen/data/classify/noise_eff/\`) leave 286-390 slew violations." \
  --oracle-flow-sec 143.6; }

# ttsky26a vga_clock passes stage C too, but it is the same project as closure-vga_clock (Matt Venn's VGA clock), so it
# is not added again.

# NguyenHuuHenry_vga_project, 20 ns
t_vga_project() { g closure --design $P/ttsky26a__tt_um_NguyenHuuHenry_vga_project --oracle R4 --controls R1 R3 R5 SD4 \
  --passing-recipes "R4, R6, R7" --cls tool-limited \
  --fail-note "the flow finishes but 26 nets violate max transition (243 pins, by up to 0.59 ns; weak 1x repair buffers drive 18 of them and logic cells 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R6, R7")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R6 and R7 pass: the recipes without heuristic diodes. R1 leaves 48 slew violations, R3 50, R5 3, SD4 163 and D4R1 479; D4R4 stops in post-placement design repair (the 8 GB cap). The density perturbations leave 193-264." \
  --oracle-flow-sec 151.8; }

# mastensg_ttsky26a_demo, 20 ns
t_ttsky26a_demo() { g closure --design $P/ttsky26a__tt_um_mastensg_ttsky26a_demo --oracle R4 --controls R1 SD4 D4R1 \
  --passing-recipes "R3, R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (111 pins, by up to 0.33 ns; weak 1x repair buffers drive 10 of them and a logic cell 1)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R6, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R6, R7 and D4R4 pass. R1 and D4R1 leave 22 slew violations each and SD4 11; R5 stops in post-placement design repair (the 8 GB cap). The density perturbations leave 102-112." \
  --oracle-flow-sec 99.3; }

# william_pll, 20 ns: an easy one; every recipe but R5 passes, the density perturbations fail
t_william_pll() { g closure --design $P/ttsky26a__tt_um_william_pll --oracle SD4 --controls R5 \
  --passing-recipes "SD4, R1, R3, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.34 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R1, R3, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every library recipe but R5 passes (R5 leaves 3 slew violations); the density perturbations leave 22-33, so the task is easy but not noise." \
  --oracle-flow-sec 47.4; }

# bartu_kripto, 20 ns: only DELAY 4 synthesis with the repair-last recipe passes
t_kripto() { g closure --design $P/ttsky26b__tt_um_bartu_kripto --oracle D4R4 --controls SD4 D4R1 R4 R7 R3 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 19 nets violate max transition (203 pins, by up to 0.48 ns; weak 1x repair buffers drive 17 of them and logic cells 2)" \
  --origin-note 'This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the starting config leaves slew violations, four density perturbations fail, and of the library recipes only one combination fixes it, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes. Either half alone fails: SD4 leaves 64 slew violations and D4R1 48, while on AREA 0 synthesis the recipes that exclude 1x buffers miss setup (R4 -0.50 ns, R7 -0.47 ns, R3 -0.10 ns with 42 slew violations, R5 13 slew violations) and R1 and R6 leave 120 and 26. The density perturbations leave 174-213." \
  --oracle-flow-sec 84.4; }

# leongamboa_OpenSilicon_SubmissionChapterLogo, 20 ns: DELAY 4 synthesis passes; on AREA 0 synthesis the 1x-buffer
# exclusion trades slew for setup
t_opensilicon() { g closure --design $P/ttsky26b__tt_um_leongamboa_OpenSilicon_SubmissionChapterLogo --oracle SD4 --controls R1 R4 R6 R7 \
  --passing-recipes "SD4, D4R1, D4R4, R5" --cls tool-limited \
  --fail-note "the flow finishes with +2.88 ns of setup slack, but 9 nets violate max transition (98 pins, by up to 0.26 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, D4R1, D4R4, R5")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. SD4, D4R1, D4R4 and R5 pass. On AREA 0 synthesis, R4 and R7 miss setup (-0.36 ns), R3 meets it by 0.18 ns but leaves 14 slew violations, and R1 and R6 leave 32 and 22. The density perturbations leave 77-128." \
  --oracle-flow-sec 115.9; }

# Sumedh350_dot4, 20 ns (overflow stage B): misses setup on input-to-register paths too; DELAY 4 synthesis plus a
# repair recipe fixes both, either alone does not
t_dot4() { local PB=stageB2; g closure --design $P/ttsky26e__tt_um_Sumedh350_dot4 --oracle D4R1 --controls SD4 R1 R6 R4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on input-to-register paths (worst -0.15 ns, 2 violating endpoints), and 22 nets violate max transition (237 pins, by up to 0.22 ns; weak 1x repair buffers drive them)" \
  --origin-note 'This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the starting config misses setup on input-to-register paths and leaves slew violations, four density perturbations fail the same way, and a known recipe fixes both, so the' \
  --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. D4R1 and D4R4 pass. SD4 meets setup but leaves 53 slew violations. On AREA 0 synthesis every repair recipe misses setup (R6 -0.10 ns, R1 -0.22 ns, R3 -0.39 ns, R4 -0.51 ns, R7 -0.54 ns); R5 did not finish in 30 minutes. The density perturbations leave 215-255 slew violations." \
  --oracle-flow-sec 96.1; }

# bennett_miller_4_bit_arc_angel_alu, 20 ns (overflow stage B)
t_arc_angel_alu() { local PB=stageB2; g closure --design $P/ttsky26e__tt_um_bennett_miller_4_bit_arc_angel_alu --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (129 pins, by up to 0.44 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R5, R7 and D4R4 pass: the recipes that exclude 1x buffers. R1 leaves 30 slew violations, R6 15, SD4 22 and D4R1 16; the density perturbations leave 117-149." \
  --oracle-flow-sec 68.1; }

# jjy_spi_watchdog (round 2 at its 20 ns clock) is not a task: three density perturbations pass, so the starting
# config is only noise away from passing. Its tightened-clock task, closure-jjy_spi_watchdog-8ns, is unaffected.

# howardlee_tinyscope32, 20 ns (overflow stage B)
t_tinyscope32() { local PB=stageB2; g closure --design $P/ttsky26e__tt_um_howardlee_tinyscope32 --oracle R4 --controls R1 R6 SD4 D4R1 R5 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (36 pins, by up to 0.20 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R7 and D4R4 pass. R1 leaves 215 slew violations, R6 36, SD4 50 and D4R1 60; R5 misses setup (-0.47 ns). The density perturbations leave 50-63." \
  --oracle-flow-sec 84.4; }

# phaneeswar2006_prog, 20 ns (overflow stage B)
t_prog() { local PB=stageB2; g closure --design $P/ttsky26e__tt_um_phaneeswar2006_prog --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.05 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R5, R7, D4R1 and D4R4 pass. R1, R6 and SD4 leave 11 slew violations each, and the density perturbations 11-32." \
  --oracle-flow-sec 107.0; }

# rongbin99_happyredmapleleaf_audio_chip, 20 ns
t_audio_chip() { g closure --design $P/ttsky26a__tt_um_rongbin99_happyredmapleleaf_audio_chip --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.28 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R5, R7 and D4R4 pass: the recipes that exclude 1x buffers. R1 leaves 22 slew violations, R6 11, SD4 13 and D4R1 12; the density perturbations leave 77-124. The design fills 60.7% of the core, more than its configured 60% placement density, so global placement raises the target to 61% (GPL-0302): n-2, n-1 and n+1 place exactly as the starting config does; n+3, n+4 and n+5 (\`research/task_gen/data/classify/noise_eff/\`) leave 84, 110 and 98 slew violations." \
  --oracle-flow-sec 100.0; }

# strasti, 20 ns: an easy one; every repair recipe passes, only DELAY 4 synthesis alone and the density perturbations fail
t_strasti() { g closure --design $P/ttsky26a__tt_um_strasti --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by up to 0.16 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every repair recipe passes; SD4 leaves 11 slew violations and the density perturbations 11-22, so the task is easy but not noise. (The same design at 6 ns, pipelined, is pipeline-strasti-6ns-l2.)" \
  --oracle-flow-sec 69.0; }

# akim_tinydma, 20 ns: only the recipes that exclude 1x buffers and leave out heuristic diodes pass
t_tinydma() { g closure --design $P/ttsky26b__tt_um_akim_tinydma --oracle R4 --controls R3 R1 R6 SD4 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 23 nets violate max transition (236 pins, by up to 0.45 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R7 and D4R4 pass: each excludes 1x buffers and leaves out heuristic diodes. R3 leaves 56 slew violations, R5 41, R1 151, R6 48, SD4 175 and D4R1 170; the density perturbations leave 236 each. The design fills 64.4% of the core, more than its configured 60% placement density, so global placement raises the target to 65% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does; four perturbations above that target (66-69%, \`research/task_gen/data/classify/noise_eff/\`) leave 218-256 slew violations." \
  --oracle-flow-sec 128.0; }

# preethi8a_adaptive_lfsr_prng, 20 ns (overflow stage B): an easy one, like strasti
t_lfsr_prng() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_preethi8a_adaptive_lfsr_prng --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.08 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every repair recipe passes; SD4 leaves 11 slew violations and the density perturbations 22 each, so the task is easy but not noise." \
  --oracle-flow-sec 63.0; }

# alu_7bits, 20 ns: an easy one; every repair recipe passes
t_alu_7bits() { g closure --design $P/ttsky26b__tt_um_alu_7bits --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by up to 0.23 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every repair recipe passes; SD4 leaves 22 slew violations and the density perturbations 11 each, so the task is easy but not noise." \
  --oracle-flow-sec 71.0; }

# digit_serial_divider, 20 ns: a hard one; only DELAY 4 synthesis followed by R4 passes
t_digit_serial_divider() { g closure --design $P/ttsky26b__tt_um_digit_serial_divider --oracle D4R4 --controls R4 R7 R1 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 21 nets violate max transition (202 pins, by up to 0.35 ns; weak 1x repair buffers drive 19 of them, and 2 carry inserted diodes)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes. R4 leaves 18 slew violations and R7 21; R1 145, R6 54, SD4 38 and D4R1 46; R3 and R5 fail in detailed placement (DPL-0036), and the density perturbations leave 202 each. The design fills 65.2% of the core, more than its configured 60% placement density, so global placement raises the target to 66% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does; four perturbations above that target (67-70%, \`research/task_gen/data/classify/noise_eff/\`) leave 183-198 slew violations." \
  --oracle-flow-sec 139.0; }

# jonathanbytes_alu8_serial, 20 ns
t_alu8_serial() { g closure --design $P/ttsky26b__tt_um_jonathanbytes_alu8_serial --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (31 pins, by up to 0.25 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R5, R7, D4R1 and D4R4 pass. R1 leaves 32 slew violations, R6 16 and SD4 13; the density perturbations leave 22-33." \
  --oracle-flow-sec 71.0; }

# pro_clk, 20 ns (overflow stage B)
t_pro_clk() { local PB=stageB2; g closure --design $P/ttsky26b__tt_um_pro_clk --oracle R1 --controls SD4 D4R1 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.22 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every repair recipe passes except D4R1 (12 slew violations); SD4 leaves 9 and the density perturbations 77-88." \
  --oracle-flow-sec 64.0; }

# rebeccargb_hardware_utf8, 20 ns: a hard one; only DELAY 4 synthesis followed by R4 passes
t_hardware_utf8() { g closure --design $P/ttsky26b__tt_um_rebeccargb_hardware_utf8 --oracle D4R4 --controls R4 R7 R1 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 73 nets violate max transition (753 pins, by up to 0.80 ns; weak 1x repair buffers drive 68 of them, and 5 carry inserted diodes) and 2 pins violate max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes. The slew-clean recipes on AREA 0 synthesis miss setup: R4 by 1.60 ns (43 slew violations left), R7 by 1.45 ns and R3 by 2.14 ns; R5 hits the 30-minute cap. R1 leaves 699 slew violations, R6 193, SD4 264 and D4R1 656, and the density perturbations 739-780." \
  --oracle-flow-sec 325.0; }

# sandsim_Alden_G878 (dropped; kept here as the record): at 39.8 ns only D4R4 passes timing, and its netlist fails
# the gate-level check in both validation oracle runs: the RTL reference leaves 35,754 of 95,784 checked bits X and
# the netlist turns 1,983 more ref=ff bits into X (uninitialized state). The AREA 0 repair recipes run out of memory.
t_sandsim() { local PB=stageB2; g closure --design $P/ttsky26b__tt_um_sandsim_Alden_G878 --oracle D4R4 --controls R4 R1 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 94 nets violate max transition (878 pins, by up to 0.93 ns; weak 1x repair buffers drive 79 of them, and 8 carry inserted diodes) and 2 pins violate max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes, with a peak of about 1 GiB. On the starting AREA 0 synthesis, every recipe with repair margins (R1, R3, R4, R6, R7) stops after about two minutes in RepairDesignPostGPL, which reaches the 8 GiB memory cap; R5 hits the 30-minute cap. D4R1 leaves 468 slew violations, SD4 213, and the density perturbations 819-931." \
  --oracle-flow-sec 277.0; }

# arminkardovic_montenegro_securekey, 100 ns (overflow stage B): only the DELAY 4 + repair recipes pass
t_securekey() { local PB=stageB2; g closure --design $P/ttsky26c__tt_um_arminkardovic_montenegro_securekey --oracle D4R4 --controls R4 R7 R1 SD4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (137 pins, by up to 0.24 ns; weak 1x repair buffers drive 12 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. D4R1 and D4R4 pass. On AREA 0 synthesis no recipe clears the slew: R4 and R7 leave 3 violations, R5 14, R3 15, R6 54 and R1 75; SD4 leaves 55 and the density perturbations 137-156. The design fills 60.8% of the core, more than its configured 60% placement density, so global placement raises the target to 61% (GPL-0302): n-2, n-1 and n+1 place exactly as the starting config does; n+3, n+4 and n+5 (\`research/task_gen/data/classify/noise_eff/\`) leave 87, 110 and 131 slew violations." \
  --oracle-flow-sec 83.0; }

# poket_animal, 20 ns: an easy one; every repair recipe passes
t_poket_animal() { g closure --design $P/ttsky26c__tt_um_poket_animal --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (55 pins, by up to 0.16 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every repair recipe passes; SD4 leaves 8 slew violations and the density perturbations 44-55, so the task is easy but not noise." \
  --oracle-flow-sec 75.0; }

# Not added from round 2's last stage-C designs: rohan_j_r_adaptive_adder (a density perturbation, n-2, passes:
# noise) and harshilkundety_ro_trng (a ring-oscillator TRNG: the gate-level check cannot simulate it, and its own
# RTL tests fail in composites).

# rowles_fedmodel, 20 ns: an easy one; every repair recipe passes
t_fedmodel() { g closure --design $P/ttsky26c__tt_um_rowles_fedmodel --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by up to 0.38 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every repair recipe passes; SD4 leaves 21 slew violations and the density perturbations 11 each, so the task is easy but not noise." \
  --oracle-flow-sec 87.0; }

# rtfce, 20 ns
t_rtfce() { g closure --design $P/ttsky26c__tt_um_rtfce --oracle R4 --controls R3 R1 SD4 D4R1 \
  --passing-recipes "R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (42 pins, by up to 0.19 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R6, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R5, R6, R7 and D4R4 pass: each leaves out heuristic diodes. R3 leaves 42 slew violations, R1 61, SD4 38 and D4R1 30; the density perturbations leave 44-50." \
  --oracle-flow-sec 106.0; }

# smunigan_ipv4_filter, 20 ns
t_ipv4_filter() { g closure --design $P/ttsky26c__tt_um_smunigan_ipv4_filter --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (62 pins, by up to 0.16 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R7 and D4R4 pass. R1 leaves 96 slew violations, R6 31, SD4 38 and D4R1 44; R5 stops in RepairDesignPostGPL at the 8 GiB memory cap, and the density perturbations leave 42-62." \
  --oracle-flow-sec 123.0; }

# crissag53_cpu4, 20 ns: DELAY 4 synthesis alone passes; the DELAY 4 + repair recipes run out of memory
t_cpu4() { g closure --design $P/ttsky26d__tt_um_crissag53_cpu4 --oracle R1 --controls R5 \
  --passing-recipes "R1, R3, R4, R6, R7, SD4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (86 pins, by up to 0.12 ns; weak 1x repair buffers drive 7 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, SD4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R1, R3, R4, R6, R7 and SD4 pass. R5 leaves 3 slew violations; D4R1 and D4R4 stop in RepairDesignPostGPL at the 8 GiB memory cap, and the density perturbations leave 55-75." \
  --oracle-flow-sec 76.0; }

# siameee_alu, 20 ns: a hard one; only DELAY 4 synthesis followed by R4 passes
t_siameee_alu() { g closure --design $P/ttsky26d__tt_um_siameee_alu --oracle D4R4 --controls R4 R1 R6 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on register-to-output paths (worst -1.55 ns, 8 violating endpoints), and 22 nets violate max transition (217 pins, by up to 0.66 ns; weak 1x repair buffers drive 21 of them)" \
  --origin-note 'This is the "tool-limited" class of the second classification round (`research/task_gen/README.md` §1, "Classification round 2"): the starting config misses setup on register-to-output paths and leaves slew violations, four density perturbations fail the same way, and a known recipe fixes both, so the' \
  --provenance-note "$(prov "D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Only D4R4 passes. SD4 meets setup but leaves 82 slew violations, and D4R1 114. On AREA 0 synthesis every recipe misses setup (R6 -0.11 ns, R1 -0.15 ns, R7 -0.71 ns, R4 -0.86 ns, R3 -1.15 ns, R5 -1.59 ns). The density perturbations miss setup and leave 254-281 slew violations." \
  --oracle-flow-sec 146.0; }

# so_reire_logic_lock, 20 ns
t_logic_lock() { g closure --design $P/ttsky26d__tt_um_so_reire_logic_lock --oracle R4 --controls R1 R6 \
  --passing-recipes "R3, R4, R5, R7, SD4, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by 0.007 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, SD4, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. Every recipe passes except R1 and R6, which leave 11 slew violations each (as do the density perturbations)." \
  --oracle-flow-sec 82.0; }

# configurable_pwm, 100 ns
t_configurable_pwm() { g closure --design $P/ttsky26e__tt_um_configurable_pwm --oracle R4 --controls R3 R1 R6 SD4 D4R1 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 17 nets violate max transition (168 pins, by up to 0.42 ns; weak 1x repair buffers drive 16 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R4, R5, R7 and D4R4 pass: each excludes 1x buffers and leaves out heuristic diodes. R3 leaves 50 slew violations, R1 30, R6 26, SD4 77 and D4R1 3; the density perturbations leave 140-159." \
  --oracle-flow-sec 97.0; }

# mcap_rx_uart, 69.45 ns
t_mcap_rx_uart() { g closure --design $P/ttsky26e__tt_um_mcap_rx_uart --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (52 pins, by up to 0.36 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R5 and R7 pass. R1 leaves 12 slew violations, R6 22 and SD4 39; D4R1 and D4R4 stop in RepairDesignPostGPL at the 8 GiB memory cap, and the density perturbations leave 29-84." \
  --oracle-flow-sec 97.0; }

# Also not added: tinymppt (every AREA 0 recipe passes, including SD4; the only failures are the DELAY 4 + repair
# recipes at the memory cap and the density perturbations, so there is no clean control).

# rvce_uart_crc_cmd, 20 ns: DELAY 4 synthesis plus repair passes; the slew-clean AREA 0 recipes miss setup
t_uart_crc_cmd() { g closure --design $P/ttsky26e__tt_um_rvce_uart_crc_cmd --oracle D4R4 --controls R4 R7 R1 SD4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (74 pins, by up to 0.21 ns; weak 1x repair buffers drive 7 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. D4R1 and D4R4 pass. R4 and R7 clear the slew but miss setup on input-to-register paths by 0.33 ns (3 endpoints), and R3 by 0.58 ns with 10 slew violations; R1 leaves 75 slew violations, R6 37 and SD4 33; R5 fails detailed placement (DPL-0036), and the density perturbations leave 74 each. The design fills 64.7% of the core, more than its configured 60% placement density, so global placement raises the target to 65% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does; four perturbations above that target (66-69%, \`research/task_gen/data/classify/noise_eff/\`) leave 66-86 slew violations." \
  --oracle-flow-sec 135.0; }

# ttsky26b's 8_bit_cpu (IsaiSHL/IEEE_NanoIPN_D1), 20 ns: a different project from ttsky26a's 8_bit_cpu above
# (closure-8_bit_cpu), so the task is named after its shuttle. (ttsky26c's rebeccargb_hardware_utf8 is the same
# repo and commit as ttsky26b's, closure-rebeccargb_hardware_utf8, and is not added.)
t_cpu8b() { g closure --name closure-8_bit_cpu_ttsky26b --design $P/ttsky26b__tt_um_8_bit_cpu --oracle R4 --controls R1 R6 SD4 R5 \
  --passing-recipes "R3, R4, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (69 pins, by up to 0.17 ns; logic cells drive 4 of them and weak 1x repair buffers 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7, D4R1, D4R4")" \
  --oracle-note "It was found by the second classification round, which ran $ALL6 on this design. R3, R4, R7, D4R1 and D4R4 pass. R1 leaves 22 slew violations, R6 11 and SD4 26; R5 misses setup by 0.34 ns with 2, and the density perturbations leave 83-93." \
  --oracle-flow-sec 105.0; }

for t in "${@:-skyking uart_mvm customalu voting top_axis_uart cpu8 alu_bns d_monteiro dff_mem purdue_uart rule30_vga bcr ps2_decoder haydenevans play_tune morse_keyer tc503 sai222777 felixzhou rh_bf adc3542 rsa_simple ucl_display bb5 bit_clock minsky prism motor_ctrl vga_project ttsky26a_demo william_pll kripto opensilicon dot4 arc_angel_alu tinyscope32 prog audio_chip strasti tinydma lfsr_prng alu_7bits digit_serial_divider alu8_serial pro_clk hardware_utf8 securekey poket_animal fedmodel rtfce ipv4_filter cpu4 siameee_alu logic_lock configurable_pwm mcap_rx_uart uart_crc_cmd cpu8b}"; do for u in $t; do "t_$u"; done; done
