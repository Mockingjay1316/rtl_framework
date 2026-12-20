#!/bin/bash
# v5 chunks (sixth round, 54 pairs): each waits for the run whose CPUs it takes over
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( while pgrep -f "pipe_search.py flows $S/cls2l" > /dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v5a.tsv cx_v5a 16-19 16-19 ) &
( while ! grep -q PIPELINE_DONE cx_v4a/stage2.log 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v5b.tsv cx_v5b 0-3 0-3 ) &
( while ! grep -q PIPELINE_DONE cx_v4c/stage2.log 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v5c.tsv cx_v5c 4-7 4-7 ) &
wait
