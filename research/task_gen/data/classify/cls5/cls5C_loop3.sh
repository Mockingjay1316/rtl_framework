#!/bin/bash
# Classification round 5, stage C: R3, R5, SD4, D4R1, R6, R7 and the density-noise runs n-2..n+2 on every design
# where a stage-B recipe passes (round2.py stagec), on one slot floating over all CPUs. Stops after stage B's loop is
# done, every overflow twin cls5B<n> too (its log ends <name>_DONE), and nothing new comes in.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while :; do
  b_done=$(grep -c CLS5B_DONE $S/cls5B_loop.log 2>/dev/null)
  if [ -f $S/cls5B/plan.json ]; then
    line=$(python3 research/task_gen/classify/round2.py stagec $S/cls5C $S/cls5B 2>&1); echo "$(date +%T) $line" >> $S/cls5C_loop.log
    cadded=$(echo "$line" | sed -n 's/.*, \([0-9]*\) with a passing recipe added.*/\1/p')
    [ -f $S/cls5C/plan.json ] && TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls5C --slots "0-19" \
      --recipes R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2 --control-recipes "" --also "" >> $S/cls5C_loop.log 2>&1
  fi
  twins_done=1
  for t in $(ls -d $S/cls5B[0-9]* 2>/dev/null); do n=${t##*/}; grep -q ${n}_DONE $S/$n.log 2>/dev/null || twins_done=0; done
  [ "${b_done:-0}" -ge 1 ] && [ $twins_done = 1 ] && [ "${cadded:-1}" = 0 ] && break
  sleep 300
done
echo CLS5C_DONE >> $S/cls5C_loop.log
