#!/usr/bin/env bash
# Generator calls for datasets/sky130-pd (batch 5: closure at a tightened clock, research/task_gen/pipeline/tighten.py).
# The clock is tightened until a zero-wire bound proves the starting config's AREA 0 synthesis infeasible
# (bound < -0.3 ns) while DELAY synthesis keeps >= 1 ns of room. Real flows then ran the starting config and
# 11 recipes at that clock (data/pipeline/search_seq_v1/clos2_flows.jsonl, clos3_flows.jsonl). A task needs one
# recipe that passes; the controls are the recipes that change only one axis. SRC = where the research outputs were produced.
# usage: build_batch5.sh [task ...]   (tasks: jjy tinyhw; default all). Re-running regenerates a task with a new
# hidden seed, so name only the tasks to (re)build.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd}
P=$SRC/tt_prep_scan
g() { python3 adapter/generate.py "$@" --out "$OUT"; }
D=research/task_gen/data/pipeline/search_seq_v1

# jjy_spi_watchdog, 20 ns -> 8 ns: bound AREA 0 -0.63 ns, DELAY 4 +2.00 ns
t_jjy() { g closure --design $P/ttsky26c__tt_um_jjy_spi_watchdog --name closure-jjy_spi_watchdog-8ns --period 8 \
  --oracle D4R4 --controls SD4 R4 R5 D4R1 --passing-recipes "D4R4, D4R7" --cls tightened \
  --fail-note "the starting config misses setup (worst slack -0.24 ns at the flow's own signoff)" \
  --origin-note "The project's own clock is 20 ns; this task tightens it to 8 ns, where a zero-wire bound (synthesis + STA with no wire load, \`research/task_gen/classify/bound_sta.py\`) proves that the starting config's AREA 0 synthesis cannot meet the clock (-0.63 ns before any wire), while DELAY 4 synthesis leaves +2.00 ns. Neither change alone is enough: DELAY 4 synthesis meets setup but leaves slew violations, and the repair recipes cannot recover AREA 0 synthesis, so the" \
  --provenance-note "- Clock-tightening search: \`$D/\` (\`tighten_map.json\`, \`tighten_plan.json\`: zero-wire bounds per clock; \`clos2_flows.jsonl\`, \`clos3_flows.jsonl\`: real flows of the starting config and 11 recipes at 8 ns, of which D4R4 and D4R7 pass)." \
  --oracle-note "It was found by the clock-tightening search, which ran the starting config, R1, R4, R5, SD0, SD4 and the DELAY 0 / DELAY 4 variants of R1, R4 and R7 at 8 ns. Only D4R4 and D4R7 pass. SD4 meets setup (+1.41 ns) but leaves 11 slew violations, D4R1 leaves 22, and R1/R4/R5 miss setup (-0.14 to -0.23 ns)." \
  --oracle-flow-sec 59.7; }

# Closure at the project's own clock, from the failure classification's unresolved designs (records in
# research/task_gen/data/classify/clos4/): recipes outside the ladder (R6, R7, SD0/SD4, D0R*/D4R*) on 11 of them.
C4=research/task_gen/data/classify/clos4
P0=$SRC/tt_prep
# tiny_hardware_authentication_engine, 20 ns: slew from logic cells chosen by AREA 0 synthesis
t_tinyhw() { g closure --design $P0/ttsky25b__tt_um_tiny_hardware_authentication_engine --oracle D4R4 --controls SD4 R4 R5 D4R1 \
  --passing-recipes "D4R4, D4R7" --cls unresolved \
  --fail-note "the flow finishes but 12 nets violate max transition (118 pins, by up to 0.31 ns)" \
  --origin-note "The failure classification (\`research/task_gen/README.md\` §1) left this design unresolved: the starting config, four density perturbations, recipes R1/R3/R4/R5 and three random configs all leave slew violations or fail the flow, although setup has +7 ns. A follow-up search with recipes outside the ladder found that DELAY 4 synthesis together with a repair-last recipe passes, while either change alone does not, so the" \
  --provenance-note "- Classification: \`research/task_gen/data/classify/cls_final.csv\` (class *unresolved*: no ladder recipe and no random config passes). Follow-up search: \`$C4/\` (\`clos4a_flows.jsonl\`: R6, R7, D4R4, D4R7; \`clos4c_flows.jsonl\`: SD4, D4R1, D0R4, D0R7, SD0)." \
  --oracle-note "It was found by the follow-up search over the classification's unresolved designs. D4R4 and D4R7 pass. SD4 alone leaves 108 slew violations, D4R1 34, R6 24, R7 6 (R4 in the classification: 6); DELAY 0 synthesis fails detailed placement during CTS. The design fills 71.0% of the core, more than its configured 70% placement density, so global placement raises the target to 72% (GPL-0302) and the four density perturbations n-2..n+2 place exactly as the starting config does (n+2 lands on that target); four perturbations above that target (73-76%, \`research/task_gen/data/classify/noise_eff/\`) leave 112-155 slew violations." \
  --oracle-flow-sec 276.5; }

for t in "${@:-jjy tinyhw}"; do for u in $t; do "t_$u"; done; done
