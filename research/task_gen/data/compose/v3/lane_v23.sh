#!/bin/bash
# One lane of the v23 queue: optionally wait for a pipeline to finish (its stage2.log ends PIPELINE_DONE), then take the
# next chunk from compose/v23q/ (lowest number first, under a lock) and run it on this lane's CPUs, until none is left.
# usage: lane_v23.sh <cpus> [<cx dir to wait for>]
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
CPUS=$1; WAIT=${2:-}
[ -n "$WAIT" ] && while [ "$(tail -n 1 $C/$WAIT/stage2.log 2>/dev/null)" != PIPELINE_DONE ]; do sleep 60; done
while :; do
  k=$(flock $C/v23q.lock bash -c 'k=$(ls '$C'/v23q | sort | head -1); [ -n "$k" ] && rm '$C'/v23q/$k; echo $k')
  [ -z "$k" ] && break
  echo "$(date +%T) lane $CPUS: v23_$k" >> $C/lane_v23.log
  MEM=8g ./local_compose.sh pairs_v23_$k.tsv cx_v23_$k $CPUS $CPUS
done
echo "$(date +%T) lane $CPUS: done" >> $C/lane_v23.log
