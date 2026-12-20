#!/bin/bash
# Classification round 3, stage C: R3, R5, SD4, D4R1, R6, R7 and the density-noise runs n-2..n+2 on every design
# where a stage-B recipe passes (round2.py stagec), on two 4-thread slots floating over all CPUs, once round 2's
# stage C loop is done. Stops after stage B's loop is done and nothing new comes in.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while ! grep -q CLS2C_DONE $S/cls2C_loop.log 2>/dev/null; do sleep 120; done
while :; do
  b_done=$(grep -c CLS3B_DONE $S/cls3B_loop.log 2>/dev/null)
  if [ -f $S/cls3B/plan.json ]; then
    line=$(python3 research/task_gen/classify/round2.py stagec $S/cls3C $S/cls3B 2>&1); echo "$(date +%T) $line" >> $S/cls3C_loop.log
    cadded=$(echo "$line" | sed -n 's/.*, \([0-9]*\) with a passing recipe added.*/\1/p')
    [ -f $S/cls3C/plan.json ] && TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls3C --slots "0-19 0-19" \
      --recipes R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2 --control-recipes "" --also "" >> $S/cls3C_loop.log 2>&1
  fi
  [ "${b_done:-0}" -ge 1 ] && [ "${cadded:-1}" = 0 ] && break
  sleep 300
done
echo CLS3C_DONE >> $S/cls3C_loop.log
