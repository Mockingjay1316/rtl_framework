#!/bin/bash
# v14 chunks (fifteenth round, seed 20270101, offset 34, --dedup-by macro; split 1-16, 17-31): v14a on 12-15 now
# (v13b is done there), v14b on 0-3 once v12c's pipeline is done.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( MEM=8g ./local_compose.sh pairs_v14a.tsv cx_v14a 12-15 12-15 ) &
( while [ "$(tail -1 $C/cx_v12c/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v14b.tsv cx_v14b 0-3 0-3 ) &
wait
