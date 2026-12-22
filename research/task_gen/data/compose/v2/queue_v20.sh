#!/bin/bash
# v20 chunks (twenty-first round, seed 20270107, offset 40, --dedup-by macro; split 1-19, 20-38): v20a on 12-15 once v19a's
# pipeline is done there, v20b on 8-11 once classification round 7 is done (CLS7_DONE in cls7_run.log).
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( while [ "$(tail -n 1 $C/cx_v19a/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v20a.tsv cx_v20a 12-15 12-15 ) &
( while ! grep -q CLS7_DONE $S/cls7_run.log 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v20b.tsv cx_v20b 8-11 8-11 ) &
wait
