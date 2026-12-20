#!/bin/bash
# v10 chunks (eleventh round, 44 pairs, seed 20261228, offset 30): v10a on 16-19 and v10b on 4-7 once round 3's
# stage-B overflow cls3B4 frees them; v10c on 0-3 after v9c.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
( while kill -0 3833899 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v10a.tsv cx_v10a 16-19 16-19 &
  MEM=8g ./local_compose.sh pairs_v10b.tsv cx_v10b 4-7 4-7 &
  wait ) &
( while kill -0 3835020 2>/dev/null; do sleep 60; done
  MEM=8g ./local_compose.sh pairs_v10c.tsv cx_v10c 0-3 0-3 ) &
wait
