#!/bin/bash
# v15 chunks (sixteenth round, seed 20270102, offset 35, --dedup-by macro; split in halves): v15a on 0-3 once v14b's
# pipeline is done there, v15b on 16-19 once round 4's stage-B twin cls4B6 is done there.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( while [ "$(tail -n 1 $C/cx_v14b/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v15a.tsv cx_v15a 0-3 0-3 ) &
( while ! grep -q cls4B6_DONE $S/cls4B6.log 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v15b.tsv cx_v15b 16-19 16-19 ) &
wait
