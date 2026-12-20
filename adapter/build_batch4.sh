#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 4: pipelining tasks from sequential designs,
# research/task_gen/pipeline/pipe_search.py over 68 sequential TT designs with per-design clock grids).
# Picked like batch 2 (original bound < -0.3 ns, a retimed variant's bound >= 0.75 ns, naive registering near
# 0 ns), then checked: the retimed RTL is latency-L equivalent to the original over two 20k-cycle random runs
# (one with resets every 1000 cycles) and is NOT equivalent at a smaller latency (else the check is vacuous).
# Oracle = the retimed variant and recipe that passed a real flow. SRC = where the research outputs were produced.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_scan
V=$SRC/pipe3/var
seq_reset() { echo "The original has $1 flip-flops, all with synchronous reset and no asynchronous reset, so ABC could retime every one of them. The miter delays \`rst_n\` by L like every other input and exercises repeated resets."; }
bnote() { echo "its zero-wire synthesis bound at $1 ns is $2 ns (best of two synthesis strategies, DELAY 0 and DELAY 4; ideal clocks, no wire delay), so even perfect placement and routing would miss timing."; }
DATA='`research/task_gen/data/pipeline/search_seq_v1/` (`bound.jsonl`, `flows.jsonl`, `plan.json`, `equiv.jsonl`,
  `dropped.tsv`, `report.md`; made by `research/task_gen/pipeline/pipe_search.py`) and `research/task_gen/README.md` §3.'
g() { python3 adapter/generate.py pipeline "$@" --data-note "$DATA" --out "$OUT"; }
# pipeline-approximate_mac-6ns-l2 was generated here and removed from the dataset on 2026-12-19: the project
# (github.com/RVCE-ECE/Approximate-Mac) has no LICENSE file at the submitted commit or at HEAD, so its files
# cannot be redistributed. generate.py now refuses such a design; the call is kept commented for the record.
# g --design $P/ttsky26d__tt_um_approximate_mac --period 6 --max-latency 2 \
#   --oracle-rtl $V/approximate_mac/ret2/src/pipe.v --oracle-recipe R1 \
#   --control "naive2=$V/approximate_mac/naive2/src/pipe.v:R1" \
#   --bound-note "$(bnote 6 −0.72)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 1.00 ns with the same recipe (1.14 ns with the starting config), and the retimed RTL with the starting config misses by 0.07 ns with 44 slew violations" \
#   --slack-note "The oracle's setup slack is +0.16 ns: it shows feasibility, not a comfortable margin." --reset-note "$(seq_reset 8)" --oracle-flow-sec 44.6
udxs() {
g --design $P/tt09__tt_um_udxs --period 8 --max-latency 2 \
  --oracle-rtl $V/udxs/ret2/src/pipe.v --oracle-recipe R1 \
  --control "naive2=$V/udxs/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 8 −2.04)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 2.15 ns with the same recipe (2.12 ns with the starting config); the retimed RTL with the starting config meets setup but has 11 slew violations" \
  --slack-note "The oracle's setup slack is +1.51 ns." --reset-note "$(seq_reset 15)" --oracle-flow-sec 42.0
}

# Flow round 7 (2026-12-20, `flows7` in data/pipeline/search_seq_v1/): the three "slew vs setup" designs, retried with
# DELAY 4 synthesis plus repair (D4R1, D4R4) and DELAY 4 alone (SD4), the recipes that classification round 2 found
# to fix that trade-off. Each now has a retimed variant that passes; naive registering with the same recipe fails.
# Run all three with: adapter/build_batch4.sh r7   (no argument runs udxs and r7)
r7() {
g --design $P/ttsky26a__tt_um_strasti --period 6 --max-latency 2 \
  --oracle-rtl $V/strasti/ret2/src/pipe.v --oracle-recipe D4R1 \
  --control "naive2=$V/strasti/naive2/src/pipe.v:D4R1" --control "sd4=$V/strasti/ret2/src/pipe.v:SD4" \
  --bound-note "$(bnote 6 −0.36)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 0.09 ns with the same recipe (0.08 ns with D4R4, 1.36 ns with R1); the retimed RTL with DELAY 4 synthesis alone (SD4) meets setup but has 11 slew violations, with R1 it has 22, and the slew-clean recipes on AREA 0 synthesis (R4, R5, R7) miss setup by 0.02-0.17 ns" \
  --slack-note "The oracle's setup slack is +0.12 ns (D4R4 gives +0.07 ns, and ret3 with D4R1 +0.91 ns at latency 3): it shows feasibility, not a comfortable margin." --reset-note "$(seq_reset 28)" --oracle-flow-sec 110.3
g --design $P/ttsky26e__tt_um_Sumedh350_dot4 --period 10 --max-latency 3 --oracle-kind iret \
  --oracle-rtl $V/sumedh350_dot4/iret3/src/pipe.v --oracle-recipe D4R4 \
  --control "naive2=$V/sumedh350_dot4/naive2/src/pipe.v:D4R4" --control "sd4=$V/sumedh350_dot4/iret3/src/pipe.v:SD4" \
  --bound-note "$(bnote 10 −0.48)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 3.74 ns with the same recipe (3.80 ns with D4R1, 2.80 ns with R1); the retimed RTL with DELAY 4 synthesis alone (SD4) meets setup but has 38 slew violations and with D4R1 4; no latency-2 variant passes (ret2 with R1 leaves 79 slew violations, with D4R1 184, and the slew-clean recipes on AREA 0 synthesis miss setup by 0.31-0.78 ns)" \
  --slack-note "The oracle's setup slack is +2.98 ns." --reset-note "$(seq_reset 58)" --oracle-flow-sec 123.1
g --design $P/ttsky26b__tt_um_vga_ascii --period 9 --max-latency 2 \
  --oracle-rtl $V/vga_ascii/ret2/src/pipe.v --oracle-recipe D4R4 \
  --control "naive2=$V/vga_ascii/naive2/src/pipe.v:D4R4" --control "sd4=$V/vga_ascii/ret2/src/pipe.v:SD4" \
  --bound-note "$(bnote 9 −0.49)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 1.16 ns with the same recipe (0.62 ns with D4R1, 2.31 ns with R1); the retimed RTL with DELAY 4 synthesis alone (SD4) meets setup but has 4 slew violations, as with D4R1, and in earlier rounds R6 left 7 slew violations while the slew-clean recipes on AREA 0 synthesis missed setup by 0.12-0.36 ns" \
  --slack-note "The oracle's setup slack is +1.78 ns." --reset-note "$(seq_reset 44)" --oracle-flow-sec 69.3
}

for t in "${@:-udxs r7}"; do for u in $t; do "$u"; done; done
