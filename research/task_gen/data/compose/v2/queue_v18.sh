#!/bin/bash
# v18 chunks (nineteenth round, seed 20270105, offset 38, --dedup-by macro; split 1-16, 17-32): v18a on 12-15 now (v17b is
# done there), v18b on 0-3 once v17a's pipeline is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( MEM=8g ./local_compose.sh pairs_v18a.tsv cx_v18a 12-15 12-15 ) &
( while [ "$(tail -n 1 $C/cx_v17a/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v18b.tsv cx_v18b 0-3 0-3 ) &
wait
