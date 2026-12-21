#!/bin/bash
# Round 6: stage B's twin cls6B3 (half of cls6B2's unstarted designs, moved by ../cls4/overflow.sh), run with round 6's
# 60-minute cap; overflow.sh's own run used 30 minutes and was stopped a minute in (its 4 jobs rerun here).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B3 --slots "0-19 0-19" \
  --recipes R1,R4,D4R4 --control-recipes "" --also ""
echo cls6B3_DONE
