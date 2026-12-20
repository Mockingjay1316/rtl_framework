#!/bin/bash
# v11 chunks (twelfth round, 51 pairs, seed 20261229, offset 31; split 1-17, 18-34, 35-51): v11a on 4-7 after
# v10b, v11b on 0-3 after v10c, v11c on 16-19 after round 3's local stage-A rerun (cls3l2).
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( while kill -0 211749 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v11a.tsv cx_v11a 4-7 4-7 ) &
( while kill -0 4076269 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v11b.tsv cx_v11b 0-3 0-3 ) &
( while kill -0 1053926 2>/dev/null; do sleep 60; done; MEM=8g ./local_compose.sh pairs_v11c.tsv cx_v11c 16-19 16-19 ) &
wait
