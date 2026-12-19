#!/bin/bash
# clos4: the failure classification's unresolved designs (own TT clock) with recipes that were not in the ladder:
# b = setup-limited (SD4, D4R1, D4R4, D4R7, D0R4), a = slew-limited (R6, R7, D4R4, D4R7)
cd ~/rtlbench/rtl_framework
export EDA_IMAGE=rtlbench/sky130-eda:3.0.17-r1 MEM=8g  # (the run exported IMAGE, which pipe_search ignores; its default is this same image)
python3 research/task_gen/pipeline/pipe_search.py flows ~/rtlbench/clos4b --slots 0-3 --recipes SD4,D4R1,D4R4,D4R7,D0R4 --control-recipes "" --also "" > ~/rtlbench/clos4b/flows.log 2>&1
python3 research/task_gen/pipeline/pipe_search.py report ~/rtlbench/clos4b > ~/rtlbench/clos4b/report.md 2>&1
python3 research/task_gen/pipeline/pipe_search.py flows ~/rtlbench/clos4a --slots 0-3 --recipes R6,R7,D4R4,D4R7 --control-recipes "" --also "" > ~/rtlbench/clos4a/flows.log 2>&1
python3 research/task_gen/pipeline/pipe_search.py report ~/rtlbench/clos4a > ~/rtlbench/clos4a/report.md 2>&1
