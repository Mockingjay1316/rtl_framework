#!/bin/bash
# Classification round 6, stage A: the default flow at each design's TT clock. cls6g (the 46 dirty designs over 8,000
# cells) on CPUs 4-7 and 8-11 with a 60-minute cap; cls6c (the 298 designs TT's metrics call clean) on CPUs 12-15 and
# 16-19 with a 30-minute cap. Round 5's stage-B twins cls5B2 and cls5B3 freed those CPUs.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
( TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6g --slots "4-7 8-11" --recipes def \
    --control-recipes "" --also "" > $S/cls6g.log 2>&1; echo CLS6G_DONE >> $S/cls6g.log ) &
( TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6c --slots "12-15 16-19" --recipes def \
    --control-recipes "" --also "" > $S/cls6c.log 2>&1; echo CLS6C_DONE >> $S/cls6c.log ) &
wait
