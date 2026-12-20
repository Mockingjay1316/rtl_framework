#!/bin/bash
# v9 chunks (tenth round, 41 pairs, seed 20261227, offset 29). v9a on 0-3 after v8a's R7 flow; v9b and then v9c run
# on amd64 CPUs 4-7 (remote_v9.sh).
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
while ps -eo args | grep -v grep | grep -q 'local_rx.sh R7 .*cx_v8a'; do sleep 60; done
MEM=8g ./local_compose.sh pairs_v9a.tsv cx_v9a 0-3 0-3
