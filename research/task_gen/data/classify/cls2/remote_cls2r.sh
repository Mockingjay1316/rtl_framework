#!/bin/bash
# cls2r: classification round 2, stage A on amd64: the default flow (the TT config at its own clock) for 106 of the
# 211 prepared TT designs that TT's own metrics mark dirty (alternate designs by cell count; the rest run locally).
# Restarted with TIMEOUT=30m after tt08_wirecube's default flow sat in detailed routing for an hour.
cd ~/rtlbench/rtl_framework
export MEM=8g TIMEOUT=30m
python3 research/task_gen/pipeline/pipe_search.py flows ~/rtlbench/cls2r --slots 4-7 --recipes def --control-recipes "" --also "" > ~/rtlbench/cls2r/flows2.log 2>&1
