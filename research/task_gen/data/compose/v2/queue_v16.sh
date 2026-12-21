#!/bin/bash
# v16 chunks (seventeenth round, seed 20270103, offset 36, --dedup-by macro; split in halves): v16a on 16-19 now that
# v15b is done there, v16b on 0-3 once v15a's pipeline is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( MEM=8g ./local_compose.sh pairs_v16a.tsv cx_v16a 16-19 16-19 ) &
( while [ "$(tail -n 1 $C/cx_v15a/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v16b.tsv cx_v16b 0-3 0-3 ) &
wait
