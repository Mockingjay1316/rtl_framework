#!/bin/bash
# v17 chunks (eighteenth round, seed 20270104, offset 37, --dedup-by macro; split 1-21, 22-42): v17a on 0-3 once v16b's
# pipeline is done there, v17b on 12-15 once round 6's stage-A half cls6c is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( while [ "$(tail -n 1 $C/cx_v16b/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v17a.tsv cx_v17a 0-3 0-3 ) &
( while ! grep -q CLS6C_DONE $S/cls6c.log 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v17b.tsv cx_v17b 12-15 12-15 ) &
wait
