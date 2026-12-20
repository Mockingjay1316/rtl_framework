#!/bin/bash
# clos4b restart (2026-12-20): josenbm dropped (SD4: 4,106 slew violations; D4R4 ran 2.5 h unfinished),
# raycast and 2048_vga_game with a 45-minute cap per flow.
cd ~/rtlbench/rtl_framework
export EDA_IMAGE=rtlbench/sky130-eda:3.0.17-r1 MEM=8g TIMEOUT=45m
python3 research/task_gen/pipeline/pipe_search.py flows ~/rtlbench/clos4b --slots 0-3 --recipes SD4,D4R1,D4R4,D4R7,D0R4 \
  --control-recipes "" --also "" --only ttsky26b__tt_um_abhinavputhran_raycast,ttsky26c__tt_um_2048_vga_game > ~/rtlbench/clos4b/flows2.log 2>&1
python3 research/task_gen/pipeline/pipe_search.py report ~/rtlbench/clos4b > ~/rtlbench/clos4b/report.md 2>&1
echo CLOS4B_DONE >> ~/rtlbench/clos4b/flows2.log
