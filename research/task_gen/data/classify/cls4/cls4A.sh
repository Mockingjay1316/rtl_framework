#!/bin/bash
# Classification round 4, stage A: the default flow at each design's TT clock, 30-minute cap. cls4l (160 designs) on
# two slots floating over all CPUs, cls4m (80, every third by cell count) on CPUs 4-7, freed by composite chunk v12a.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
( TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls4l --slots "0-19 0-19" --recipes def \
    --control-recipes "" --also "" > $S/cls4l.log 2>&1; echo CLS4L_DONE >> $S/cls4l.log ) &
( TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls4m --slots "4-7" --recipes def \
    --control-recipes "" --also "" > $S/cls4m.log 2>&1; echo CLS4M_DONE >> $S/cls4m.log ) &
wait
