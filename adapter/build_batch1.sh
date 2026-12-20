#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 1): every other design / composite instance from the research
# workstreams whose oracle is already known. SRC = where the research outputs were produced.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
# closure, tool-limited (oracle R4; R1 as a failing control where R1 fails)
g closure --design $P/ttsky25a__tt_um_sortaALUAriaMitra --oracle R4 --passing-recipes "R1, R3, R4, R5" \
  --fail-note "the flow finishes but 2 nets violate max transition (by up to 0.21 ns; weak 1x repair buffers drive them)" --oracle-flow-sec 62.9
g closure --design $P/ttsky25a__tt_um_stochastic_integrator_tt9_CL123abc --oracle R4 --controls R1 R3 --passing-recipes "R4" \
  --fail-note "the flow finishes but 16 nets violate max transition (by up to 0.47 ns; weak 1x repair buffers drive them)" --oracle-note "It was found by the failure classification, which ran the default config, four density perturbations, recipes R1/R3/R4/R5 and random configs on this design. The design fills 62.9% of the core, more than its configured 60% placement density, so global placement raises the target to 63% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does; four perturbations above that target (64-67%, \`research/task_gen/data/classify/noise_eff/\`) leave 159-206 slew violations." \
  --oracle-flow-sec 166.2
g closure --design $P/ttsky25a__tt_um_vga_clock --oracle R4 --controls R1 --passing-recipes "R3, R4, R5" \
  --fail-note "the flow finishes but 4 nets violate max transition (by up to 0.16 ns; weak 1x repair buffers drive them)" --oracle-note "It was found by the failure classification, which ran the default config, four density perturbations, recipes R1/R3/R4/R5 and random configs on this design. The design fills 60.3% of the core, more than its configured 60% placement density, so global placement raises the target to 61% (GPL-0302): n-2, n-1 and n+1 place exactly as the starting config does; four perturbations above that target (62-65%, \`research/task_gen/data/classify/noise_eff/\`) leave 43-68 slew violations." \
  --oracle-flow-sec 110.2
g closure --design $P/ttsky26b__tt_um_arfanghani_design1_top --oracle R4 --controls R1 --passing-recipes "R3, R4, R5" \
  --fail-note "the flow finishes but 5 nets violate max transition (by up to 0.04 ns; weak 1x repair buffers drive them)" --oracle-flow-sec 72.1
g closure --design $P/ttsky26b__tt_um_dean_foulds_ai_accelerator --oracle R4 --controls R1 R3 --passing-recipes "R4, R5" \
  --fail-note "the flow finishes but 22 nets violate max transition (by up to 0.34 ns; weak 1x repair buffers drive them)" --oracle-flow-sec 132.4
g closure --design $P/ttsky26d__tt_um_ternara_tau_seed --oracle R4 --controls R1 R3 --passing-recipes "R4" \
  --fail-note "the flow finishes but 19 nets violate max transition (by up to 0.58 ns; mostly weak 1x repair buffers drive them)" --oracle-flow-sec 78.9
g closure --design $P/ttsky26e__tt_um_flex_mac --oracle R4 --controls R1 R3 --passing-recipes "R4" \
  --fail-note "the flow finishes but 18 nets violate max transition (by up to 0.29 ns; weak 1x repair buffers drive them, one net carries inserted antenna diodes)" --oracle-note "It was found by the failure classification, which ran the default config, four density perturbations, recipes R1/R3/R4/R5 and random configs on this design. The design fills 61.6% of the core, more than its configured 60% placement density, so global placement raises the target to 62% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does (n+2 lands on that target); four perturbations above that target (63-66%, \`research/task_gen/data/classify/noise_eff/\`) leave 194-222 slew violations." \
  --oracle-flow-sec 119.8
# closure, search-limited (oracle = the random config that passed; every fixed recipe fails)
g closure --design $P/ttsky25a__tt_um_mikael --cls search-limited --oracle rand2 \
  --oracle-overrides adapter/oracles/ttsky25a__tt_um_mikael__rand2.json --controls R4 R5 \
  --fail-note "the flow finishes but setup fails on input-to-register paths" --oracle-flow-sec 45.3
g closure --design $P/ttsky26a__tt_um_LH_TapeoutMultiplier --cls search-limited --oracle rand2 \
  --oracle-overrides adapter/oracles/ttsky26a__tt_um_LH_TapeoutMultiplier__rand2.json --controls R4 R5 \
  --fail-note "the flow finishes but setup fails on input-to-output paths and 12 nets violate max transition" --oracle-flow-sec 49.5
# compose: the other instances of the composition pilot (research/task_gen/README.md §2)
C=$SRC/compose
g compose --instance $C/pilot_smoke/inst/cx_Electom_cla_Richard28277 --comp-a $C/comp/tt08__tt_um_Electom_cla_4bits \
  --comp-b $C/comp/tt08__tt_um_Richard28277 --oracle R4 --controls R4 --oracle-flow-sec 120.5
g compose --instance $C/pilot_v0/inst/cx_Richard28277_cejmu --comp-a $C/comp/tt08__tt_um_Richard28277 \
  --comp-b $C/comp/tt08__tt_um_cejmu --oracle R4 --controls R4 --oracle-flow-sec 130.6
g compose --instance $C/pilot_v0/inst/cx_cejmu_tmkong_rgb_m --comp-a $C/comp/tt08__tt_um_cejmu \
  --comp-b $C/comp/tt08__tt_um_tmkong_rgb_mixer --oracle R4 --controls R4 --oracle-flow-sec 121.1
g compose --instance $C/pilot_v0/inst/cx_lfsr_stevej_lif_sfiguerr --comp-a $C/comp/tt09__tt_um_lfsr_stevej \
  --comp-b $C/comp/tt09__tt_um_lif_sfiguerr --oracle R4 --controls R4 --oracle-flow-sec 95.8
g compose --instance $C/pilot_v0/inst/cx_lif_sfiguerr_rebeccargb_s --comp-a $C/comp/tt09__tt_um_lif_sfiguerr \
  --comp-b $C/comp/tt09__tt_um_rebeccargb_styler --oracle R4 --controls R4 --oracle-flow-sec 126.8
g compose --instance $C/pilot_v0/inst/cx_rebeccargb_s_Electom_cla --comp-a $C/comp/tt09__tt_um_rebeccargb_styler \
  --comp-b $C/comp/tt08__tt_um_Electom_cla_4bits --oracle R5 --controls R4 R1 --oracle-flow-sec 150.6
