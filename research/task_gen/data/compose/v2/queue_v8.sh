#!/bin/bash
# v8 chunks (ninth round, 53 pairs, seed 20261226, offset 23). v8a on 0-3 after v7b; v8b on 16-19 (flows on 16-19
# and 4-7) after the pipeline flow round 8 (pipe_search PID 255578); v8c runs on amd64 (remote_v8c.sh).
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( while ! grep -q PIPELINE_DONE cx_v7b/stage2.log 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v8a.tsv cx_v8a 0-3 0-3 ) &
( while kill -0 255578 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v8b.tsv cx_v8b 16-19 "16-19 4-7" ) &
wait
