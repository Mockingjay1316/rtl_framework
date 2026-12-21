#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 7: closure tasks from the third classification round,
# research/task_gen/classify/round2.py on a fresh draw of TT designs, research/task_gen/data/classify/cls3/).
# 237 TT designs that TT's own metrics mark dirty ran the default flow at their TT clock (stage A); the ones that
# complete but fail signoff ran R1, R4 and D4R4 (stage B); the ones where a stage-B recipe passes ran R3, R5, SD4,
# D4R1, R6, R7 and four density perturbations of the starting config (stage C). As in batch 6, a design whose
# density perturbations all fail and where a library recipe passes is "tool-limited"; the controls are recipes that
# fail. A design whose repo already gave a task (the same project taped out on another shuttle) is not added.
# SRC = where the research outputs were produced.
# usage: build_batch7.sh [task ...]   (tasks: dlfloatmac gamepad_pmod aria_games tinytone mbist ode_plotter serdes simonsays sjsu
# sjsu_vga_music melody bch secengine demoscene sine_chirp sriaxi cfg_wdt advun ooo_cpu rak_design2 basic_na
# signal_detector present gen_onda terre krv8 reaction_game sqrt8 axis_fifo adc8 dosci pmodvga06 pwm_spice
# spi_reg_bank multiface morse beam_steer charlieplex dual_lfsr crc16 dsp_top okforth trinity; default all). Re-running
# regenerates a task with a new hidden seed, so name only the tasks to (re)build. PB=stageB2 points prov() at the
# overflow stage-B file (cls3B2) for designs that ran there; PB=stageB3/stageB4 and PC=stageC2 likewise.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_r3
D=research/task_gen/data/classify/cls3
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
ORIGIN='This is the "tool-limited" class of the third classification round (`research/task_gen/README.md` §1, "Classification round 3"): the design meets setup with room to spare at its TT clock, four density perturbations of the starting config fail the same way, and a known recipe fixes it, so the'
prov() { echo "- Classification round 3: \`$D/\` (\`stageA_flows.jsonl\`: default flows of the 237 designs; \`${PB:-stageB}_flows.jsonl\`: R1, R4, D4R4; \`${PC:-stageC}_flows.jsonl\`: R3, R5, SD4, D4R1, R6, R7 and the density perturbations n-2..n+2). Recipes that pass: $1.${2:+ $2}"; }
depr() { echo "The starting config sets the deprecated OpenLane 1 variable \`PL_TARGET_DENSITY\` ($1); LibreLane translates it and lets it override \`PL_TARGET_DENSITY_PCT\`, so the density perturbations moved that variable."; }
ALL6="the starting config, four density perturbations and recipes R1, R3, R4, R5, R6, R7, SD4, D4R1 and D4R4"
FOUND="It was found by the third classification round, which ran $ALL6 on this design."

# Not added (the same repo already gave a round-2 task): tt08's meriac_play_tune (closure-meriac_play_tune) and
# tt09's rebeccargb_hardware_utf8 (closure-rebeccargb_hardware_utf8).

# dlfloatmac, 25 ns: a hard one; it misses setup at the start, and only DELAY 4 synthesis followed by R4 passes
t_dlfloatmac() { g closure --design $P/ttcad25a__tt_um_dlfloatmac --oracle D4R4 --controls R4 R7 R1 R6 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but misses setup on register-to-register paths (worst -0.41 ns, 3 violating endpoints), and 45 nets violate max transition (469 pins, by up to 0.43 ns; weak 1x repair buffers drive 42 of them)" \
  --origin-note 'This comes from the third classification round (`research/task_gen/README.md` §1, "Classification round 3"): the starting config misses setup and leaves slew violations, four density perturbations fail too, and of the library recipes only one combination fixes it, so the' \
  --provenance-note "$(prov "D4R4" "$(depr 0.6)")" \
  --oracle-note "$FOUND Only D4R4 passes. SD4 meets setup but leaves 67 slew violations, and D4R1 22. On AREA 0 synthesis R1 and R6 meet setup but leave 82 and 31 slew violations; R7 misses setup by 0.17 ns, R3 by 0.24 ns, R4 by 0.86 ns and R5 by 1.64 ns. The density perturbations miss setup by 0.38-0.59 ns and leave 397-438 slew violations." \
  --oracle-flow-sec 109.0; }

# gamepad_pmod_demo, 20 ns: DELAY 4 synthesis plus repair passes; excluding 1x buffers with fanout 6 costs setup
t_gamepad_pmod() { g closure --design $P/ttcad25a__tt_um_gamepad_pmod_demo --oracle D4R4 --controls R4 R7 R1 SD4 R5 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (116 pins, by up to 0.21 ns; weak 1x repair buffers drive 9 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. On AREA 0 synthesis the recipes that exclude 1x buffers with fanout 6 clear the slew but miss setup on register-to-register paths (R3 -0.64 ns, R7 -0.79 ns, R4 -0.97 ns); R1 leaves 14 slew violations, R5 4 and R6 7, SD4 49, and the density perturbations 74-116." \
  --oracle-flow-sec 78.0; }

# ultra_tiny_cpu (dropped; kept here as the record): at 20 ns R4, R6 and R7 pass, but the R4 netlist fails the
# gate-level check in both validation oracle runs: from cycle 12 its uo_out is X where the RTL drives 0 (3,988
# mismatches; the RTL drives no X). The DELAY 4 + repair recipes run out of memory.
t_ultra_tiny_cpu() { g closure --design $P/ttcad25a__tt_um_ultra_tiny_cpu --oracle R4 --controls R3 R1 R5 SD4 \
  --passing-recipes "R4, R6, R7" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (67 pins, by up to 0.28 ns; weak 1x repair buffers drive 4 of them and logic cells 3)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R6, R7")" \
  --oracle-note "$FOUND R4, R6 and R7 pass. R3 leaves 42 slew violations, R1 18, R5 4 and SD4 29; D4R1 and D4R4 stop in RepairDesignPostGPL at the 8 GiB memory cap, and the density perturbations leave 73-110." \
  --oracle-flow-sec 74.0; }

# Not added: lcd_controller_Andres078 (a density perturbation, n+2, passes: noise).
# Not added: enjimneering_tts_top (40 ns; R5 and D4R4 pass, R3/R4/R7 run out of memory): both passing netlists fail
# the gate-level screen (3,991 mismatches; the RTL leaves 25,108 output bit-cycles X).

# AriaMitraGames, 20 ns
t_aria_games() { g closure --design $P/ttsky25a__tt_um_AriaMitraGames --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (45 pins, by up to 0.41 ns; weak 1x repair buffers drive them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R1, R6 and SD4 leave 11 slew violations each, and the density perturbations 33-46." \
  --oracle-flow-sec 68.0; }

# tinytone, 20 ns (overflow stage B)
t_tinytone() { local PB=stageB2; g closure --design $P/ttsky25b__tt_um_tinytone --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (108 pins, by up to 0.24 ns; weak 1x repair buffers drive 9 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R1 leaves 32 slew violations, R6 21 and SD4 7; the density perturbations leave 86-109." \
  --oracle-flow-sec 70.0; }

# mbist, 20 ns
t_mbist() { g closure --design $P/ttsky25a__tt_um_mbist --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (36 pins, by up to 0.07 ns; weak 1x repair buffers drive 3 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass: the recipes that exclude 1x buffers. R1 leaves 101 slew violations, R6 60, SD4 53 and D4R1 28; the density perturbations leave 22-45." \
  --oracle-flow-sec 77.0; }

# bad_ode_plotter_vga, 20 ns (overflow stage B; the design's own config asks for 90% placement density)
t_ode_plotter() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_bad_ode_plotter_vga --oracle R1 --controls R6 R4 SD4 D4R1 \
  --passing-recipes "R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (75 pins, by up to 0.42 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, D4R4")" \
  --oracle-note "$FOUND R1 and D4R4 pass. R3, R4, R6 and R7 each leave 2 slew violations, D4R1 22, R5 24 and SD4 39; the density perturbations leave 54-87." \
  --oracle-flow-sec 96.0; }

# serdes, 20 ns
t_serdes() { g closure --design $P/ttsky25a__tt_um_serdes --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (77 pins, by up to 0.23 ns; weak 1x repair buffers drive all 7)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every repair recipe passes; SD4 leaves 11 slew violations and the density perturbations 40-77, so the task is easy but not noise." \
  --oracle-flow-sec 76.0; }

# simonsays, 20 ns
t_simonsays() { g closure --design $P/ttsky25a__tt_um_simonsays --oracle D4R4 --controls R4 R7 R1 SD4 \
  --passing-recipes "D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (108 pins, by up to 0.54 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4")" \
  --oracle-note "$FOUND D4R1 and D4R4 pass. On AREA 0 synthesis R4 and R7 leave 3 slew violations, R5 11, R3 17, R6 42 and R1 43; SD4 leaves 22 and the density perturbations 108-128. n-1 and n-2 fall below the design's utilization (59.6%), where global placement keeps the starting config's 60% target (GPL-0302) and places as it does; n+3 and n+4 (\`research/task_gen/data/classify/noise_eff/\`) leave 118 and 97 slew violations." \
  --oracle-flow-sec 87.0; }

# sjsu (VGA bouncing logo), 20 ns
t_sjsu() { g closure --design $P/ttsky25a__tt_um_sjsu --oracle D4R4 --controls R4 R7 R1 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 21 nets violate max transition (225 pins, by up to 0.34 ns; weak 1x repair buffers drive 20 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. On AREA 0 synthesis the recipes that exclude 1x buffers with fanout 6 clear the slew but miss setup (R3 -0.41 ns, R4 and R7 -0.25 ns), and R5 runs out of memory (8 GB) in the post-placement repair; R1 leaves 30 slew violations, R6 11, SD4 33 and D4R1 36, and the density perturbations 178-215." \
  --oracle-flow-sec 135.0; }

# sjsu_vga_music, 20 ns
t_sjsu_vga_music() { g closure --design $P/ttsky25a__tt_um_sjsu_vga_music --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (15 pins, by up to 0.27 ns; a weak 1x repair buffer drives one)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every repair recipe passes; SD4 leaves 11 slew violations and the density perturbations 11-22, so the task is easy but not noise." \
  --oracle-flow-sec 67.0; }

# Melody_Generator_JLANordhal, 20 ns (its default flow ran on amd64, and a local rerun for the slew detail gave the
# same values)
t_melody() { g closure --design $P/ttsky26a__tt_um_Melody_Generator_JLANordhal --oracle SD4 --controls R4 R7 R3 \
  --passing-recipes "SD4, R1, R5, R6, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (99 pins, by up to 0.25 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R1, R5, R6, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4 passes (setup +11.72 ns), as do R1, R5, R6, D4R1 and D4R4. R4 and R7 leave 3 slew violations and R3 31; the density perturbations leave 109-120." \
  --oracle-flow-sec 56.0; }

# Not added (no clean control: every recipe passes, SD4 included; only the density perturbations fail): LFSR,
# advaittej_stopwatch and sap_alexanderholden.

# bch_code_15_7_2, 20 ns (overflow stage B): the slowest closure task, 11-15 minutes a flow
t_bch() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_bch_code_15_7_2 --oracle R6 --controls R1 R4 SD4 \
  --passing-recipes "R6, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (35 pins, by up to 0.49 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R6, D4R4")" \
  --oracle-note "$FOUND R6 and D4R4 pass. R1, which differs from R6 only by heuristic diode insertion, leaves 25 slew violations; the recipes that exclude 1x buffers miss setup (R3 -0.34 ns, R7 -0.37 ns, R5 -0.60 ns, R4 -0.89 ns); D4R1 leaves 26 slew violations, SD4 40, and the density perturbations 22-47. Its flows take 11-15 minutes, the longest of the closure tasks. n-1 and n-2 fall below the design's utilization (59.1%), where global placement keeps the starting config's 60% target (GPL-0302) and places as it does; n+3 and n+4 (\`research/task_gen/data/classify/noise_eff/\`) leave 11 and 33 slew violations." \
  --oracle-flow-sec 767.0; }

# The noise check is vacuous when the design fills more of the core than its configured placement density: global
# placement raises the target to fit (GPL-0302) and n-2..n+2 place exactly as the starting config does. Such designs
# also ran four perturbations above that target (t+1..t+4, research/task_gen/data/classify/noise_eff/).
clamp() { echo "The design fills $1% of the core, more than its configured $2% placement density, so global placement raises the target to $3% (GPL-0302); the four density perturbations n-2..n+2 ask for at most that target and place exactly as the starting config does ($4 slew violations each); four perturbations above that target ($5%, \`research/task_gen/data/classify/noise_eff/\`) leave $6."; }

# chidam_secengine, 20 ns (overflow stage B)
t_secengine() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_chidam_secengine --oracle D4R4 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 54 nets violate max transition (494 pins, by up to 0.93 ns; weak 1x repair buffers drive 44 of them) and 4 pins exceed max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R4 leaves 24 slew violations, R7 31 (and misses setup by 0.01 ns), R6 93, SD4 291, R3 418 (setup -0.08 ns) and R1 450; R5 synthesizes past the tile (122% utilization, GPL-0301) and D4R1 fails detailed placement (DPL-0036). $(clamp 79.7 60 80 494 81-84 "411-501 slew violations")" \
  --oracle-flow-sec 335.0; }

# demoscenettsky, 20 ns (overflow stage B)
t_demoscene() { local PB=stageB2; g closure --design $P/ttsky26a__tt_um_demoscenettsky --oracle D4R4 --controls R7 R4 R6 SD4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 26 nets violate max transition (273 pins, by up to 0.61 ns; weak 1x repair buffers drive 25 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. The recipes that exclude 1x buffers miss setup (R7 -0.34 ns with no slew violation left, R3 -0.43 ns, R4 -0.64 ns); R6 leaves 27 slew violations, R1 and SD4 62 and D4R1 87; R5 fails detailed placement (DPL-0036). $(clamp 66.9 60 67 273 68-71 "294-350 slew violations and miss setup by 0.10-0.47 ns")" \
  --oracle-flow-sec 140.0; }

# dheeeraaj_sine_chirp_beacon, 20 ns (its default flow ran on amd64; a local rerun for the slew detail gave the same values)
t_sine_chirp() { g closure --design $P/ttsky26a__tt_um_dheeeraaj_sine_chirp_beacon --oracle R6 --controls R1 D4R1 SD4 \
  --passing-recipes "R6, R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (53 pins, by up to 0.09 ns; weak 1x repair buffers drive 4 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R6, R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R6 passes, as do R3, R4, R5, R7 and D4R4. R1, which differs from R6 only by heuristic diode insertion, leaves 22 slew violations, D4R1 11 and SD4 60; the density perturbations leave 53-69." \
  --oracle-flow-sec 61.0; }

# sriaxi4lite_top, 20 ns
t_sriaxi() { g closure --design $P/ttsky26a__tt_um_sriaxi4lite_top --oracle D4R1 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R1, D4R4, R5" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (44 pins, by up to 0.11 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4, R5")" \
  --oracle-note "$FOUND D4R1 passes, as do D4R4 and R5. R4 and R7 leave 4 slew violations, R6 9, R3 14, R1 18 and SD4 20; the density perturbations leave 33 each (at different setup slack, so they do move the placement)." \
  --oracle-flow-sec 69.0; }

# CFG_WDT, 20 ns (its default flow ran on amd64; a local rerun for the slew detail gave the same values)
t_cfg_wdt() { g closure --design $P/ttsky26b__tt_um_CFG_WDT --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (53 pins, by up to 0.28 ns; weak 1x repair buffers drive all 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R1 leaves 26 slew violations, R6 17 and SD4 11; the density perturbations leave 44-55." \
  --oracle-flow-sec 79.0; }

# advun, 20 ns (its default flow ran on amd64; a local rerun for the slew detail gave the same values)
t_advun() { g closure --design $P/ttsky26b__tt_um_advun --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 13 nets violate max transition (139 pins, by up to 0.20 ns; weak 1x repair buffers drive all 13)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R1 and R6 leave 10 slew violations each and SD4 50; the density perturbations leave 114-153." \
  --oracle-flow-sec 65.0; }

# amin_hong_ooo_cpu, 20 ns
t_ooo_cpu() { g closure --design $P/ttsky26b__tt_um_amin_hong_ooo_cpu --oracle D4R4 --controls R7 R4 R6 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 26 nets violate max transition (265 pins, by up to 0.66 ns; weak 1x repair buffers drive 24 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R7 leaves 10 slew violations, R4 13, SD4 39, D4R1 70, R6 93, R3 127 and R1 330, and R5 runs out of memory (8 GB) in the post-placement repair; the density perturbations leave 301-310." \
  --oracle-flow-sec 92.0; }

# arfanghani_design2_top, 20 ns (a different project from the first classification's closure-arfanghani_design1_top
# by the same author, in its own repo)
t_rak_design2() { g closure --design $P/ttsky26b__tt_um_arfanghani_design2_top --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (99 pins, by up to 0.25 ns; weak 1x repair buffers drive all 9)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every repair recipe passes; SD4 leaves 31 slew violations and the density perturbations 97-117, so the task is easy but not noise." \
  --oracle-flow-sec 70.0; }

# basic_na, 20 ns
t_basic_na() { g closure --design $P/ttsky26b__tt_um_basic_na --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (88 pins, by up to 0.27 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every repair recipe passes except R5, which runs out of memory (8 GB) in the post-placement repair; SD4 leaves 11 slew violations and the density perturbations 48-110." \
  --oracle-flow-sec 71.0; }

# signal_detector, 20 ns (overflow stage C)
t_signal_detector() { local PC=stageC2; g closure --design $P/ttsky26a__tt_um_signal_detector --oracle R1 --controls SD4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but one net violates max transition (11 pins, by up to 0.16 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND Every repair recipe passes; SD4 and each density perturbation leave the same net's 11 slew violations, so the task is easy but not noise." \
  --oracle-flow-sec 53.0; }

# present (PRESENT block cipher), 20 ns (its default flow ran on amd64; a local rerun for the slew detail gave the
# same values)
t_present() { g closure --design $P/ttsky26a__tt_um_present --oracle D4R4 --controls R6 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 51 nets violate max transition (374 pins, by up to 0.76 ns; weak 1x repair buffers drive 31 of them) and one pin exceeds max capacitance" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R1, R3, R4, R5 and R7 fail detailed placement (DPL-0036); R6 leaves 128 slew violations, SD4 57 and D4R1 216. $(clamp 74.7 71 75 374 76-79 "369 slew violations (76%) or fail detailed placement (77-79%)")" \
  --oracle-flow-sec 118.0; }

# Not added: cycho (D4R1 and D4R4 pass; both netlists fail the gate-level screen: 2,726 mismatches, the RTL leaves
# about 39,800 output bit-cycles X).

# gen_onda, 20 ns
t_gen_onda() { g closure --design $P/ttsky26b__tt_um_gen_onda --oracle R1 --controls SD4 D4R4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7, D4R1" --cls tool-limited \
  --fail-note "the flow finishes but 9 nets violate max transition (94 pins, by up to 0.13 ns; weak 1x repair buffers drive 8 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7, D4R1")" \
  --oracle-note "$FOUND Every repair recipe passes except D4R4, which leaves 3 slew violations; SD4 leaves 39 and the density perturbations 88-102." \
  --oracle-flow-sec 67.0; }

# jasonbrave_terre, 20 ns
t_terre() { g closure --design $P/ttsky26b__tt_um_jasonbrave_terre --oracle R1 --controls D4R1 SD4 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 21 nets violate max transition (219 pins, by up to 0.50 ns; weak 1x repair buffers drive 17 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R4")" \
  --oracle-note "$FOUND R1 passes, as do R3, R4, R6, R7 and D4R4. D4R1 leaves 4 slew violations and SD4 52, and R5 runs out of memory (8 GB) in the post-placement repair; the density perturbations leave 201-223." \
  --oracle-flow-sec 96.0; }

# krv8_ieee, 20 ns
t_krv8() { g closure --design $P/ttsky26b__tt_um_krv8_ieee --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (115 pins, by up to 0.46 ns; weak 1x repair buffers drive 9 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7, D4R4")" \
  --oracle-note "$FOUND R4, R7 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 28 slew violations, and R5 clears the slew but misses setup by 1.11 ns; R6 leaves 33, SD4 36, D4R1 38 and R1 55; the density perturbations leave 104-138." \
  --oracle-flow-sec 101.0; }

# Not added: quadpulse_pwm (a density perturbation, n+2, passes: noise); pranavUl_ascon_aead128 (every repair recipe
# but R1 passes, but both screened netlists, R6 and R4, fail the gate-level check: from cycle 643 uo_out is X where
# the RTL drives 0/1, 3,357 mismatches).

# reaction_game, 20 ns
t_reaction_game() { g closure --design $P/ttsky26b__tt_um_reaction_game --oracle R1 --controls SD4 R5 \
  --passing-recipes "R1, R3, R4, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (22 pins, by up to 0.09 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R1 passes, as do R3, R4, R6, R7, D4R1 and D4R4. R5 clears the slew but misses setup by 0.08 ns; SD4 leaves 18 slew violations and the density perturbations 11-22." \
  --oracle-flow-sec 85.0; }

# sqrt8_ieee, 20 ns (overflow stage B)
t_sqrt8() { local PB=stageB4; g closure --design $P/ttsky26b__tt_um_sqrt8_ieee --oracle R4 --controls R1 R6 SD4 D4R1 \
  --passing-recipes "R3, R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (44 pins, by up to 0.13 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7 and D4R4 pass: the recipes that exclude 1x buffers. R6 leaves 9 slew violations, R1 18, D4R1 22 and SD4 44; the density perturbations leave 44-55." \
  --oracle-flow-sec 53.0; }

# tt08_axis_fifo_fwft_bkenololo, 20 ns (overflow stage B)
t_axis_fifo() { local PB=stageB4; g closure --design $P/ttsky26b__tt_um_tt08_axis_fifo_fwft_bkenololo --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 24 nets violate max transition (243 pins, by up to 0.51 ns; weak 1x repair buffers drive 16 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 218 slew violations; R6 leaves 25, R1 40, D4R1 144 and SD4 153; the density perturbations leave 186-261." \
  --oracle-flow-sec 84.0; }

# william_adc8, 74 ns (overflow stage B)
t_adc8() { local PB=stageB4; g closure --design $P/ttsky26b__tt_um_william_adc8 --oracle R1 --controls SD4 D4R1 D4R4 \
  --passing-recipes "R1, R3, R4, R5, R6, R7" --cls tool-limited \
  --fail-note "the flow finishes but 6 nets violate max transition (66 pins, by up to 0.10 ns; weak 1x repair buffers drive all 6)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R4, R5, R6, R7")" \
  --oracle-note "$FOUND Every repair recipe on the starting synthesis passes (R1, R3, R4, R5, R6, R7); the DELAY 4 ones do not (D4R4 leaves 3 slew violations, SD4 8 and D4R1 11), and the density perturbations leave 33-75." \
  --oracle-flow-sec 50.0; }

# dosci_500hz, 20 ns (overflow stage B)
t_dosci() { local PB=stageB4; g closure --design $P/ttsky26c__tt_um_dosci_500hz --oracle SD4 --controls R1 \
  --passing-recipes "SD4, R3, R4, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 12 nets violate max transition (111 pins, by up to 0.55 ns; weak 1x repair buffers drive all 12)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4 passes, as does every repair recipe but R1 (R3, R4, R5, R6, R7, D4R1, D4R4); R1 leaves 20 slew violations and the density perturbations 111-122." \
  --oracle-flow-sec 60.0; }

# ehofmannbr_pmodvga_06, 40 ns (overflow stage B)
t_pmodvga06() { local PB=stageB4; g closure --design $P/ttsky26c__tt_um_ehofmannbr_pmodvga_06 --oracle SD4 --controls R1 R6 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (53 pins, by up to 0.05 ns; weak 1x repair buffers drive 4 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4 passes, as do R3, R4, R5, R7, D4R1 and D4R4; R1 leaves 33 slew violations and R6 22, and the density perturbations 21-55." \
  --oracle-flow-sec 56.0; }

# pwm_spice, 20 ns (overflow stages B and C)
t_pwm_spice() { local PB=stageB3; local PC=stageC2; g closure --design $P/ttsky26c__tt_um_pwm_spice --oracle R1 --controls SD4 R4 \
  --passing-recipes "R1, R3, R5, R6, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 4 nets violate max transition (42 pins, by up to 0.17 ns; weak 1x repair buffers drive all 4)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R5, R6, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R1 passes, as do R3, R5, R6, R7, D4R1 and D4R4. R4 clears the slew but misses setup by 0.33 ns; SD4 leaves 11 slew violations and the density perturbations 31-42." \
  --oracle-flow-sec 55.0; }

# spi_reg_bank, 20 ns (overflow stages B and C)
t_spi_reg_bank() { local PB=stageB3; local PC=stageC2; g closure --design $P/ttsky26c__tt_um_spi_reg_bank --oracle D4R4 --controls R5 R6 R1 SD4 D4R1 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 14 nets violate max transition (145 pins, by up to 0.54 ns; weak 1x repair buffers drive 11 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. R3, R4 and R7 run out of memory (8 GB) in the post-placement repair, and R5 leaves 16 slew violations; SD4 leaves 11, D4R1 14, R6 33 and R1 56; the density perturbations leave 142-160." \
  --oracle-flow-sec 57.0; }

# ESTJETM_MULTIFACE, 20 ns (overflow stages B and C)
t_multiface() { local PB=stageB3; local PC=stageC2; g closure --design $P/ttsky26d__tt_um_ESTJETM_MULTIFACE --oracle R4 --controls R3 R1 R6 SD4 \
  --passing-recipes "R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 7 nets violate max transition (66 pins, by up to 0.39 ns; weak 1x repair buffers drive 6 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7, D4R1 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 14 slew violations, and R1, R6 and SD4 11 each; the density perturbations leave 77-88." \
  --oracle-flow-sec 52.0; }

# samyak_krish_morse_codec, 20 ns (overflow stage C)
t_morse() { local PC=stageC2; g closure --design $P/ttsky26d__tt_um_samyak_krish_morse_codec --oracle D4R4 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (110 pins, by up to 0.35 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. The recipes that exclude 1x buffers miss setup (R3 -0.28 ns with 10 slew violations left, R4 and R7 -0.25 ns), and R5 fails detailed placement (DPL-0036); D4R1 leaves 18 slew violations, R6 25, SD4 26 and R1 57. $(clamp 62.8 60 63 110 64-67 "66-125 slew violations")" \
  --oracle-flow-sec 141.0; }

# kennanlau_beam_steer, 20 ns
t_beam_steer() { g closure --design $P/ttsky26e__tt_um_kennanlau_beam_steer --oracle R6 --controls R1 R7 R4 SD4 \
  --passing-recipes "R6, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (84 pins, by up to 0.21 ns; weak 1x repair buffers drive 7 of them), with only 0.87 ns of setup slack" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R6, D4R4")" \
  --oracle-note "$FOUND R6 and D4R4 pass. R1 (R6 plus heuristic diodes) leaves 16 slew violations; the recipes that exclude 1x buffers miss setup (R7 -0.46 ns, R3 -0.52, R4 -0.86, R5 -1.19); D4R1 leaves 54 slew violations and SD4 105, and the density perturbations 77-120." \
  --oracle-flow-sec 79.0; }

# charlieplex, 20 ns (overflow stage C)
t_charlieplex() { local PC=stageC2; g closure --design $P/ttsky26e__tt_um_charlieplex --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 35 nets violate max transition (377 pins, by up to 0.64 ns; weak 1x repair buffers drive 34 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 110 slew violations, R6 119, SD4 159 and R1 271; D4R1 leaves 14, and the density perturbations 383-432." \
  --oracle-flow-sec 124.0; }

# Not added: seeded_prng (every recipe passes, SD4 included: no clean control); dma_multi_channel (its R6 and R4
# netlists fail the gate-level screen: uo_out is X from cycle 17 where the RTL drives 0, 3,981 mismatches);
# tmartins_ro_trng_12x8 (its ring oscillators instantiate sky130 cells in the RTL, so the RTL cannot be simulated as
# the reference, and a TRNG's output is not deterministic anyway).

# sclw_dual_lfsr, 20 ns
t_dual_lfsr() { g closure --design $P/ttsky26e__tt_um_sclw_dual_lfsr --oracle R1 --controls SD4 R4 D4R1 \
  --passing-recipes "R1, R3, R5, R6, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 8 nets violate max transition (85 pins, by up to 0.13 ns; weak 1x repair buffers drive all 8)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R5, R6, D4R4")" \
  --oracle-note "$FOUND R1 passes, as do R3, R5, R6 and D4R4. R4 and R7 clear the slew but miss setup (-0.47 and -0.42 ns); D4R1 leaves 56 slew violations and SD4 69, and the density perturbations 55-77." \
  --oracle-flow-sec 147.0; }

# tarun135678_crc16, 20 ns
t_crc16() { g closure --design $P/ttsky26e__tt_um_tarun135678_crc16 --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 2 nets violate max transition (20 pins, by up to 0.02 ns; weak 1x repair buffers drive both)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R1 and R6 leave 20 slew violations each and SD4 22; the density perturbations leave 11-33." \
  --oracle-flow-sec 83.0; }

# dsp_top, 20 ns (default from the local stage-A rerun, cls3l2)
t_dsp_top() { g closure --design $P/ttsky26b__tt_um_dsp_top --oracle R1 --controls SD4 R4 D4R1 \
  --passing-recipes "R1, R3, R5, R6, R7" --cls tool-limited \
  --fail-note "the flow finishes but 3 nets violate max transition (31 pins, by up to 0.20 ns; weak 1x repair buffers drive all 3), with only 0.77 ns of setup slack" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R1, R3, R5, R6, R7")" \
  --oracle-note "$FOUND R1 passes, as do R3, R5, R6 and R7. R4 clears the slew but misses setup by 0.35 ns, D4R1 and D4R4 miss setup and leave slew violations (14 and 4), and SD4 leaves 29; the density perturbations leave 31-51." \
  --oracle-flow-sec 67.0; }

# okforth_ieee, 20 ns (default from the local stage-A rerun, cls3l2)
t_okforth() { g closure --design $P/ttsky26b__tt_um_okforth_ieee --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R5, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 14 nets violate max transition (154 pins, by up to 0.24 ns; weak 1x repair buffers drive all 14)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R5, R7, D4R4")" \
  --oracle-note "$FOUND R4, R5, R7 and D4R4 pass. R3 (R7 plus heuristic diodes) leaves 26 slew violations; SD4 leaves 10, R6 17, D4R1 22 and R1 49, and the density perturbations 143-154." \
  --oracle-flow-sec 71.0; }

# Not added: Logy_FMAC (every recipe passes, SD4 included: no clean control).

# trinity_nano, 20 ns (default from the local stage-A rerun, cls3l2). R1, R3, R4, R6 and R7 reach the memory cap, so
# they are not controls.
t_trinity() { g closure --design $P/ttsky26b__tt_um_trinity_nano --oracle D4R1 --controls SD4 \
  --passing-recipes "D4R1, D4R4, R5" --cls tool-limited \
  --fail-note "the flow finishes but 10 nets violate max transition (105 pins, by up to 0.42 ns; weak 1x repair buffers drive all 10)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R1, D4R4, R5")" \
  --oracle-note "$FOUND D4R1, D4R4 and R5 pass. R1, R3, R4, R6 and R7 run out of memory (8 GB) in the post-placement repair (RepairDesignPostGPL), and SD4 leaves 22 slew violations. $(clamp 46.3 45 47 105 48-51 "76-115 slew violations")" \
  --oracle-flow-sec 72.0; }

# dilip951_cpu_systolic_array, 20 ns (default from cls3l2). D4R1 and D4R4 reach the memory cap: not controls.
t_systolic() { g closure --design $P/ttsky26c__tt_um_dilip951_cpu_systolic_array --oracle R4 --controls R5 R6 R1 SD4 \
  --passing-recipes "R3, R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (53 pins, by up to 0.10 ns; weak 1x repair buffers drive all 5)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R7")" \
  --oracle-note "$FOUND R3, R4 and R7 pass. R5 clears the slew but misses setup by 0.56 ns; R6 leaves 33 slew violations, R1 and SD4 49; D4R1 and D4R4 run out of memory (8 GB) in the post-placement repair; the density perturbations leave 42-54." \
  --oracle-flow-sec 73.0; }

# multi_precision_mult, 20 ns (default from cls3l2)
t_mpmult() { g closure --design $P/ttsky26c__tt_um_multi_precision_mult --oracle D4R4 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R4, R5" --cls tool-limited \
  --fail-note "the flow finishes but 27 nets violate max transition (279 pins, by up to 0.32 ns; weak 1x repair buffers drive all 27)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4, R5")" \
  --oracle-note "$FOUND D4R4 and R5 pass. The other recipes that exclude 1x buffers miss setup (R7 -0.37 ns, R4 -0.61, R3 -0.69 with 40 slew violations left); D4R1 leaves 12 slew violations, SD4 18, R6 33 and R1 88, and the density perturbations 242-289." \
  --oracle-flow-sec 81.0; }

# colbywonn_poly_synth, 20 ns (default from cls3l2). D4R4 reaches the memory cap: not a control.
t_poly_synth() { g closure --design $P/ttsky26c__tt_um_colbywonn_poly_synth --oracle R4 --controls R3 R6 R1 SD4 \
  --passing-recipes "R4, R7" --cls tool-limited \
  --fail-note "the flow finishes but 35 nets violate max transition (357 pins, by up to 0.50 ns; weak 1x repair buffers drive 34 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R4, R7")" \
  --oracle-note "$FOUND R4 and R7 pass. R3 (R7 plus heuristic diodes) leaves 66 slew violations and R5 misses setup by 0.92 ns; D4R1 leaves 56, SD4 116, R6 133 and R1 365, and D4R4 runs out of memory (8 GB) in the post-placement repair. The design fills 60.1% of the core, more than its configured 60% placement density, so global placement raises the target to 61% (GPL-0302): n-2, n-1 and n+1 (which asks for exactly 61%) place as the starting config does, and only n+2 (62%) changes the placement (332 slew violations); three perturbations above it (63-65%, \`research/task_gen/data/classify/noise_eff/\`) leave 335-380." \
  --oracle-flow-sec 117.0; }

# delariveragustavo_Proyecto002, 20 ns (default from cls3l2)
t_proyecto002() { g closure --design $P/ttsky26d__tt_um_delariveragustavo_Proyecto002 --oracle R4 --controls R1 R6 SD4 \
  --passing-recipes "R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 11 nets violate max transition (121 pins, by up to 0.19 ns; weak 1x repair buffers drive all 11)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND R3, R4, R5, R7, D4R1 and D4R4 pass. R6 leaves 10 slew violations, SD4 19 and R1 32; the density perturbations leave 87-133." \
  --oracle-flow-sec 82.0; }

# surchechil_synth, 20 ns (default from cls3l2)
t_surchechil() { g closure --design $P/ttsky26d__tt_um_surchechil_synth --oracle SD4 --controls R1 R6 \
  --passing-recipes "SD4, R3, R4, R5, R7, D4R1, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 1 net violates max transition (11 pins, by up to 0.03 ns; a weak 1x repair buffer drives it)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R3, R4, R5, R7, D4R1, D4R4")" \
  --oracle-note "$FOUND SD4 passes, as do R3, R4, R5, R7, D4R1 and D4R4. R6 leaves 11 slew violations and R1 22, and the density perturbations 11 each." \
  --oracle-flow-sec 68.0; }

# vga_diiegofp, 20 ns (default from cls3l2)
t_vga_diiegofp() { g closure --design $P/ttsky26d__tt_um_vga_diiegofp --oracle SD4 --controls D4R1 R3 \
  --passing-recipes "SD4, R1, R4, R5, R6, R7, D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 16 nets violate max transition (176 pins, by up to 0.32 ns; weak 1x repair buffers drive all 16)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "SD4, R1, R4, R5, R6, R7, D4R4")" \
  --oracle-note "$FOUND SD4 passes, as do R1, R4, R5, R6, R7 and D4R4. D4R1 leaves 14 slew violations and R3 (R7 plus heuristic diodes) 26; the density perturbations leave 143-187." \
  --oracle-flow-sec 65.0; }

# priyaasuti_sea, 20 ns (default from cls3l2)
t_sea() { g closure --design $P/ttsky26e__tt_um_priyaasuti_sea --oracle D4R4 --controls R4 R7 R6 SD4 \
  --passing-recipes "D4R4" --cls tool-limited \
  --fail-note "the flow finishes but 21 nets violate max transition (223 pins, by up to 0.60 ns; weak 1x repair buffers drive all 21)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4")" \
  --oracle-note "$FOUND Only D4R4 passes. The recipes that exclude 1x buffers miss setup (R3 -0.91 ns with 42 slew violations left, R7 -1.37, R4 -1.48), and R5 fails detailed placement (DPL-0036); SD4 leaves 31 slew violations, R6 61, R1 143 and D4R1 374. $(clamp 66.4 60 67 223 68-71 "229-277 slew violations")" \
  --oracle-flow-sec 199.0; }

# enjimneering_spi_mem, 20 ns. R7 also passes, with 0.00 ns of setup slack; D4R4, as close to R4, has 9.97 ns.
t_spi_mem() { g closure --design $P/ttsky26b__tt_um_enjimneering_spi_mem --oracle D4R4 --controls R4 R3 R6 SD4 \
  --passing-recipes "D4R4, R5, R7" --cls tool-limited \
  --fail-note "the flow finishes but 5 nets violate max transition (53 pins, by up to 0.17 ns; weak 1x repair buffers drive 4 of them)" \
  --origin-note "$ORIGIN" --provenance-note "$(prov "D4R4, R5, R7")" \
  --oracle-note "$FOUND D4R4, R5 and R7 pass (R7 with 0.00 ns of setup slack). R4 clears the slew but misses setup by 0.92 ns and R3 by 0.07 ns; R6 and SD4 leave 20 slew violations, D4R1 23 and R1 31, and the density perturbations 33-66." \
  --oracle-flow-sec 92.0; }

for t in "${@:-dlfloatmac gamepad_pmod aria_games tinytone mbist ode_plotter serdes simonsays sjsu sjsu_vga_music melody bch secengine demoscene sine_chirp sriaxi cfg_wdt advun ooo_cpu rak_design2 basic_na signal_detector present gen_onda terre krv8 reaction_game sqrt8 axis_fifo adc8 dosci pmodvga06 pwm_spice spi_reg_bank multiface morse beam_steer charlieplex dual_lfsr crc16 dsp_top okforth trinity systolic mpmult poly_synth proyecto002 surchechil vga_diiegofp sea spi_mem}"; do for u in $t; do "t_$u"; done; done
