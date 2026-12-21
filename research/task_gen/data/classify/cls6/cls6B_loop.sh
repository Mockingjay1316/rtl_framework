#!/bin/bash
# Classification round 6, stage B: R1, R4 and D4R4 on every stage-A design whose default flow completes but fails
# signoff (round2.py stageb), on one slot floating over all CPUs. Stops once stage A is done and nothing new comes in.
# Stage A is cls6g and cls6c.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while :; do
  line=$(python3 research/task_gen/classify/round2.py stageb $S/cls6B $S/cls6g $S/cls6c 2>&1); echo "$(date +%T) $line" >> $S/cls6B_loop.log
  added=$(echo "$line" | sed -n 's/.*, \([0-9]*\) designs added.*/\1/p')
  [ -f $S/cls6B/plan.json ] && TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B --slots "0-19" \
    --recipes R1,R4,D4R4 --control-recipes "" --also "" >> $S/cls6B_loop.log 2>&1
  grep -q CLS6G_DONE $S/cls6g.log 2>/dev/null && grep -q CLS6C_DONE $S/cls6c.log 2>/dev/null && [ "${added:-1}" = 0 ] && break
  sleep 300
done
echo CLS6B_DONE >> $S/cls6B_loop.log
