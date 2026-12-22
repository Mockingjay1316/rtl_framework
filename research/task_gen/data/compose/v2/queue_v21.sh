#!/bin/bash
# v21 chunks (twenty-second round, seed 20270108, offset 41, --dedup-by macro; split 1-15, 16-29): v21a now on floating
# cores 0-19 (the load had fallen to about 14 on 20 cores), v21b on 0-3 once v19b's pipeline is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( MEM=8g ./local_compose.sh pairs_v21a.tsv cx_v21a 0-19 0-19 ) &
( while [ "$(tail -n 1 $C/cx_v19b/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v21b.tsv cx_v21b 0-3 0-3 ) &
wait
