#!/bin/bash
# v22 chunks (twenty-third round, seed 20270109, offset 42, --dedup-by macro; split 1-12, 13-24): v22a now on floating
# cores 0-19 (the load had fallen to about 11 on 20 cores), v22b on 16-19 once v20b's pipeline is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( MEM=8g ./local_compose.sh pairs_v22a.tsv cx_v22a 0-19 0-19 ) &
( while [ "$(tail -n 1 $C/cx_v20b/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v22b.tsv cx_v22b 16-19 16-19 ) &
wait
