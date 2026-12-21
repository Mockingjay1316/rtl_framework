#!/bin/bash
# Classification round 5, stage B: R1, R4 and D4R4 on every stage-A design whose default flow completes but fails
# signoff (round2.py stageb), on one slot floating over all CPUs. Stops once stage A is done and nothing new comes in.
# Stage A is cls5l, its overflow twin cls5l2 and cls5m.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while :; do
  line=$(python3 research/task_gen/classify/round2.py stageb $S/cls5B $S/cls5l $S/cls5l2 $S/cls5m 2>&1); echo "$(date +%T) $line" >> $S/cls5B_loop.log
  added=$(echo "$line" | sed -n 's/.*, \([0-9]*\) designs added.*/\1/p')
  [ -f $S/cls5B/plan.json ] && TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls5B --slots "0-19" \
    --recipes R1,R4,D4R4 --control-recipes "" --also "" >> $S/cls5B_loop.log 2>&1
  grep -q CLS5L_DONE $S/cls5l.log 2>/dev/null && grep -q CLS5M_DONE $S/cls5m.log 2>/dev/null && grep -q cls5l2_DONE $S/cls5l2.log 2>/dev/null && [ "${added:-1}" = 0 ] && break
  sleep 300
done
echo CLS5B_DONE >> $S/cls5B_loop.log
