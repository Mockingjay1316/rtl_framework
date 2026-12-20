#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 2: pipelining tasks from research/task_gen/pipeline/pipe_search.py).
# Designs: purely combinational TT blocks; clock P and latency L picked from the bound grid (orig bound < -0.3 ns,
# a retimed variant's bound >= 0.75 ns, naive in+out registering at about 0 ns), oracle = the retimed variant and
# recipe that passed a real flow with the best slack. SRC = where the research outputs were produced.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_scan
V=$SRC/pipe2/var
COMB="The original is purely combinational (no state, so reset plays no part in its outputs); the miter still exercises repeated resets."
bnote() { echo "its zero-wire synthesis bound at $1 ns is $2 ns (best of three synthesis strategies, ideal clocks, no wire delay), so even perfect placement and routing would miss timing."; }
DATA='`research/task_gen/data/pipeline/search_v1/` (`bound.jsonl`, `flows.jsonl`, `plan.json`, `report.md`; made by
  `research/task_gen/pipeline/pipe_search.py`) and `research/task_gen/README.md` §3.'
g() { python3 adapter/generate.py pipeline "$@" --data-note "$DATA" --out "$OUT"; }
base() {
g --design $P/tt09__tt_um_array_mult_structural_sectionD_group3 --period 5 --max-latency 2 \
  --oracle-rtl $V/array_mult_structural_sectiond_group3/ret2/src/pipe.v --oracle-recipe R1 \
  --control "naive2=$V/array_mult_structural_sectiond_group3/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 5 −1.20)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.16 ns with the same recipe" \
  --slack-note "The oracle's setup slack is +0.51 ns." --reset-note "$COMB" --oracle-flow-sec 38.6
g --design $P/tt09__tt_um_b_2_array_multiplier --period 4 --max-latency 2 \
  --oracle-rtl $V/b_2_array_multiplier/ret2/src/pipe.v --oracle-recipe none \
  --control "naive2=$V/b_2_array_multiplier/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 4 −0.71)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.13 ns even with recipe R1" \
  --slack-note "The oracle's setup slack is small (+0.15 ns): it shows feasibility, not a comfortable margin." --reset-note "$COMB" --oracle-flow-sec 35.4
g --design $P/ttsky26d__tt_um_bpaiz_multiplier --period 5 --max-latency 2 \
  --oracle-rtl $V/bpaiz_multiplier/ret2/src/pipe.v --oracle-recipe none \
  --control "naive2=$V/bpaiz_multiplier/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 5 −1.03)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.23 ns even with recipe R1" \
  --slack-note "The oracle's setup slack is +0.53 ns." --reset-note "$COMB" --oracle-flow-sec 34.4
g --design $P/ttsky26b__tt_um_IEEE_perceptron --period 4 --max-latency 3 \
  --oracle-rtl $V/ieee_perceptron/ret3/src/pipe.v --oracle-recipe R1 \
  --control "naive2=$V/ieee_perceptron/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 4 −0.39)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.21 ns with the same recipe, and the retimed 2-stage version misses by up to 0.02 ns, so the third stage is needed" \
  --slack-note "The oracle's slack is small (setup +0.03 ns, hold +0.05 ns): it shows feasibility, not a comfortable margin." --reset-note "$COMB" --oracle-flow-sec 36.8
g --design $P/ttsky25a__tt_um_vedic_4x4 --period 4 --max-latency 3 \
  --oracle-rtl $V/vedic_4x4/ret3/src/pipe.v --oracle-recipe none \
  --control "naive2=$V/vedic_4x4/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 4 −0.77)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.44 ns even with recipe R1, and the retimed 2-stage version misses by 0.16 ns or more" \
  --slack-note "The oracle's setup slack is small (+0.08 ns): it shows feasibility, not a comfortable margin." --reset-note "$COMB" --oracle-flow-sec 34.0
g --design $P/ttsky26c__tt_um_vedic_mult --period 4 --max-latency 3 \
  --oracle-rtl $V/vedic_mult/ret3/src/pipe.v --oracle-recipe R1 \
  --control "naive2=$V/vedic_mult/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 4 −0.80)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.58 ns with the same recipe" \
  --slack-note "The oracle's setup slack is small (+0.07 ns): it shows feasibility, not a comfortable margin." --reset-note "$COMB" --oracle-flow-sec 43.5
# Added 2026-12-19, after a second flow round on the three near-miss designs (recipes R3 and R5 on ret2 / ret3 /
# iret3; same search directory, results appended to flows.jsonl).
g --design $P/tt08__tt_um_kb2ghz_xalu --period 4 --max-latency 3 \
  --oracle-rtl $V/kb2ghz_xalu/ret3/src/pipe.v --oracle-recipe R3 \
  --control "naive2=$V/kb2ghz_xalu/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 4 −0.87)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.54 ns with recipe R1 and 0.76 ns with R4, and the retimed 2-stage version misses by 0.00 ns or more with R5, so the third stage is needed" \
  --slack-note "The oracle's slack is small (setup +0.02 ns, hold +0.03 ns): it shows feasibility, not a comfortable margin." --reset-note "$COMB" --oracle-flow-sec 55.1
g --design $P/tt09__tt_um_secd_8_array_mult --period 4 --max-latency 2 \
  --oracle-rtl $V/secd_8_array_mult/ret2/src/pipe.v --oracle-recipe R5 \
  --control "naive2=$V/secd_8_array_mult/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 4 −0.85)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.85 ns with recipe R1 and 0.95 ns with R4; the same retimed RTL misses by 0.17 ns with default settings and 0.18 ns with R1" \
  --slack-note "The oracle's slack is small (setup +0.04 ns, hold +0.04 ns): it shows feasibility, not a comfortable margin." --reset-note "$COMB" --oracle-flow-sec 41.8
}

# Flow round 7 (2026-12-20, `flows7`; same search directory, results appended to flows.jsonl): alu_bns, the one
# combinational pick where no recipe passed (ret3 + R1 kept 20 slew violations, slew-clean recipes missed setup),
# retried with DELAY 4 synthesis plus repair (D4R1, D4R4) and DELAY 4 alone (SD4). ret2 + D4R4 passes.
r7() {
g --design $P/ttsky26a__tt_um_alu_bns --period 8 --max-latency 2 \
  --oracle-rtl $V/alu_bns/ret2/src/pipe.v --oracle-recipe D4R4 \
  --control "naive2=$V/alu_bns/naive2/src/pipe.v:D4R4" --control "sd4=$V/alu_bns/ret2/src/pipe.v:SD4" \
  --bound-note "$(bnote 8 −1.84)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 2.09 ns with the same recipe (2.00 ns with D4R1); the retimed RTL with DELAY 4 synthesis alone (SD4) meets setup but has 11 slew violations and with D4R1 12; in the first flow rounds R1 left 20 slew violations (ret3, +0.40 ns) and R3, R4 and R5 missed setup by 0.13-0.35 ns" \
  --slack-note "The oracle's setup slack is +1.30 ns." --reset-note "$COMB" --oracle-flow-sec 67.8
}

# usage: build_batch2.sh [base] [r7]   (no argument runs both)
for t in "${@:-base r7}"; do for u in $t; do "$u"; done; done
