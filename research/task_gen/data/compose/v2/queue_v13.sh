#!/bin/bash
# v13 chunks (fourteenth round, seed 20261231, offset 33; split in halves): v13a on 8-11 now (round 3's stage B is
# done there), v13b on 12-15 once the stage-B loop exits.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
S=/tmp/claude-1000/s/593711279443/scratchpad
cd $C
( MEM=8g ./local_compose.sh pairs_v13a.tsv cx_v13a 8-11 8-11 ) &
( while ! grep -q CLS3B_DONE $S/cls3B_loop.log 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v13b.tsv cx_v13b 12-15 12-15 ) &
wait
