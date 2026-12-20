#!/bin/bash
# v7 chunks (eighth round, 50 pairs). v7a on 16-19 after v6b's R7 flow; v7b on 0-3 after v5b; v7c on 4-7 after v5c.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( while ps -eo args | grep -v grep | grep -q 'local_rx.sh R7 cx_v6b'; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v7a.tsv cx_v7a 16-19 16-19 ) &
( while ! grep -q PIPELINE_DONE cx_v5b/stage2.log 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v7b.tsv cx_v7b 0-3 0-3 ) &
( while ! grep -q PIPELINE_DONE cx_v5c/stage2.log 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v7c.tsv cx_v7c 4-7 4-7 ) &
wait
