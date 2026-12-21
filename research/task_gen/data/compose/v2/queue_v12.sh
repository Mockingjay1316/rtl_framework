#!/bin/bash
# v12 chunks (thirteenth round, 42 pairs, seed 20261230, offset 32; split 1-14, 15-28, 29-42): v12a on 4-7 now (the
# v10c/v11a R7 pass is done), v12b on floating cores after the local v9b rerun, v12c on 0-3 after v11b.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( MEM=8g ./local_compose.sh pairs_v12a.tsv cx_v12a 4-7 4-7 ) &
( while kill -0 2131965 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v12b.tsv cx_v12b 0-19 0-19 ) &
( while kill -0 1058272 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v12c.tsv cx_v12c 0-3 0-3 ) &
wait
