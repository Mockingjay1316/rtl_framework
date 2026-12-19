#!/bin/bash
# clos4c: tiny_hardware_authentication_engine (TT clock 20 ns), which passes with D4R4 / D4R7 in clos4a:
# does DELAY synthesis alone, with R1, or DELAY 0 synthesis also pass?
cd ~/rtlbench/rtl_framework
export MEM=8g
python3 research/task_gen/pipeline/pipe_search.py flows ~/rtlbench/clos4c --slots 4-7 --recipes SD4,D4R1,D0R4,D0R7,SD0 --control-recipes "" --also "" > ~/rtlbench/clos4c/flows.log 2>&1
python3 research/task_gen/pipeline/pipe_search.py report ~/rtlbench/clos4c > ~/rtlbench/clos4c/report.md 2>&1
