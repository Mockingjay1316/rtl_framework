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
g --design $P/tt09__tt_um_udxs --period 8 --max-latency 2 \
  --oracle-rtl $V/udxs/ret2/src/pipe.v --oracle-recipe R1 \
  --control "naive2=$V/udxs/naive2/src/pipe.v:R1" \
  --bound-note "$(bnote 8 −2.04)" --controls-note "the naive pipeline (register all inputs and outputs, no retiming) fails setup by 2.15 ns with the same recipe (2.12 ns with the starting config); the retimed RTL with the starting config meets setup but has 11 slew violations" \
  --slack-note "The oracle's setup slack is +1.51 ns." --reset-note "$(seq_reset 15)" --oracle-flow-sec 42.0
