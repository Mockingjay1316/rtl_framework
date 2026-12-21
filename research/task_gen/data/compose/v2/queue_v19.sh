#!/bin/bash
# v19 chunks (twentieth round, seed 20270106, offset 39, --dedup-by macro; split 1-14, 15-27): v19a on 12-15 now (v18a is
# done there), v19b on 0-3 once v18b's pipeline is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( MEM=8g ./local_compose.sh pairs_v19a.tsv cx_v19a 12-15 12-15 ) &
( while [ "$(tail -n 1 $C/cx_v18b/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v19b.tsv cx_v19b 0-3 0-3 ) &
wait
