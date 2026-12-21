#!/bin/bash
# Classification round 5, stage A: the default flow at each design's TT clock, 30-minute cap. cls5l (89 designs) on
# CPUs 8-11 and 12-15, freed by round 4's stage-B twins cls4B7 and cls4B8; cls5m (45, every third by cell count) on
# CPUs 4-7 once round 4's stage-C twin cls4C3 is done there.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
( TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls5l --slots "8-11 12-15" --recipes def \
    --control-recipes "" --also "" > $S/cls5l.log 2>&1; echo CLS5L_DONE >> $S/cls5l.log ) &
( while ! grep -q cls4C3_DONE $S/cls4C3.log 2>/dev/null; do sleep 60; done
  TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls5m --slots "4-7" --recipes def \
    --control-recipes "" --also "" > $S/cls5m.log 2>&1; echo CLS5M_DONE >> $S/cls5m.log ) &
wait
