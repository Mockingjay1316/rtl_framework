#!/bin/bash
# v4 chunks (fifth round, 54 pairs): each waits for the run whose slots it takes over
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( while ! grep -q R7_PASS_DONE r7_pass_cands.txt 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v4a.tsv cx_v4a 0-3 0-3 ) &
( while ! grep -q R5_DONE remote_v2c/stage2_r5.log 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v4b.tsv cx_v4b 4-7 4-7 ) &
( while pgrep -f "pipe_search.py flows $S/cls2l" > /dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v4c.tsv cx_v4c 16-19 16-19 ) &
wait
