#!/bin/bash
# One lane of a round's chunk queue (compose/<round>q/): optionally wait for a process to exit (the lane of the previous
# round on the same CPUs), then take the next chunk (lowest number first, under a lock) and run local_compose.sh on this
# lane's CPUs, until none is left. lane_v23.sh is the same for v23 alone.
# A chunk is not started while the root disk has under 400 GB free (added after the disk filled on 2026-12-22).
# usage: lane.sh <round> <cpus> [<pid to wait for>]
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
R=$1; CPUS=$2; WAIT=${3:-}
[ -n "$WAIT" ] && while kill -0 $WAIT 2>/dev/null; do sleep 60; done
while :; do
  # free-space guard: take no new chunk while the root disk has under 400 GB free
  while [ "$(df --output=avail -BG / | tail -1 | tr -dc 0-9)" -lt 400 ]; do sleep 300; done
  k=$(flock $C/${R}q.lock bash -c 'k=$(ls '$C'/'$R'q | sort | head -1); [ -n "$k" ] && rm '$C'/'$R'q/$k; echo $k')
  [ -z "$k" ] && break
  echo "$(date +%T) lane $CPUS: ${R}_$k" >> $C/lane_$R.log
  MEM=8g ./local_compose.sh pairs_${R}_$k.tsv cx_${R}_$k $CPUS $CPUS
done
echo "$(date +%T) lane $CPUS: done" >> $C/lane_$R.log
