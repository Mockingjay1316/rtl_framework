#!/bin/bash
# Classification round 4, stage B: R1, R4 and D4R4 on every stage-A design whose default flow completes but fails
# signoff (round2.py stageb), on one slot floating over all CPUs. Stops once stage A is done and nothing new comes in.
# Stage A is cls4l, cls4m and cls4l2 (half of cls4l's designs, moved to CPUs 16-19 once composite chunk v11c was done).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while :; do
  line=$(python3 research/task_gen/classify/round2.py stageb $S/cls4B $S/cls4l $S/cls4l2 $S/cls4m 2>&1); echo "$(date +%T) $line" >> $S/cls4B_loop.log
  added=$(echo "$line" | sed -n 's/.*, \([0-9]*\) designs added.*/\1/p')
  [ -f $S/cls4B/plan.json ] && TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls4B --slots "0-19" \
    --recipes R1,R4,D4R4 --control-recipes "" --also "" >> $S/cls4B_loop.log 2>&1
  grep -q CLS4L_DONE $S/cls4l.log 2>/dev/null && grep -q CLS4M_DONE $S/cls4m.log 2>/dev/null && grep -q cls4l2_DONE $S/cls4l2.log 2>/dev/null && [ "${added:-1}" = 0 ] && break
  sleep 300
done
echo CLS4B_DONE >> $S/cls4B_loop.log
