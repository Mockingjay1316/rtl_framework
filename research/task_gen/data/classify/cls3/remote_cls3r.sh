#!/bin/bash
# cls3r: classification round 3, stage A on amd64: the default flow (the TT config at its own clock) for 79 of the
# 237 prepared round-3 TT designs (every third design by cell count; the rest run locally), on CPUs 0-3 once the
# cross13 grading (direct_grade.py, PID 475357) is done. v8c holds CPUs 4-7.
cd ~/rtlbench/rtl_framework
while kill -0 475357 2>/dev/null; do sleep 60; done
export MEM=8g TIMEOUT=30m
python3 research/task_gen/pipeline/pipe_search.py flows ~/rtlbench/cls3r --slots 0-3 --recipes def --control-recipes "" --also "" > ~/rtlbench/cls3r/flows.log 2>&1
