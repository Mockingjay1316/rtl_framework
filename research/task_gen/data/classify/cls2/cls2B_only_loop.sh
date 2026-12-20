#!/bin/bash
# Classification round 2, stage B (R1, R4, D4R4 on designs whose default flow completed but failed signoff),
# in a loop until stage A is done on both machines. Stage C runs in its own loop (cls2C_loop.sh).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while pgrep -f "pipe_search.py flows $S/cls2B " > /dev/null; do sleep 60; done
while :; do
  timeout 120 ssh -o BatchMode=yes mockingjay@10.0.0.156 'cd ~/rtlbench/rtl_framework && python3 -c "
import sys; sys.path.insert(0, \"research/task_gen/pipeline\")
import pipe_search as p; p.collect(\"/home/mockingjay/rtlbench/cls2r\")"' < /dev/null > /dev/null 2>&1
  timeout 120 scp -q mockingjay@10.0.0.156:rtlbench/cls2r/flows.jsonl $S/cls2r/flows.jsonl < /dev/null
  line=$(python3 research/task_gen/classify/round2.py stageb $S/cls2B $S/cls2l $S/cls2r 2>&1); echo "$(date +%T) $line" >> $S/cls2B_loop.log
  added=$(echo "$line" | sed -n 's/.*, \([0-9]*\) designs added.*/\1/p')
  a_done=$(( $(wc -l < $S/cls2l/flows.jsonl) + $(wc -l < $S/cls2r/flows.jsonl) ))
  TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls2B --slots "8-11 12-15" \
    --recipes R1,R4,D4R4 --control-recipes "" --also "" >> $S/cls2B_loop.log 2>&1
  [ "$a_done" -ge 211 ] && [ "${added:-1}" = 0 ] && break
  sleep 300
done
echo CLS2B_DONE >> $S/cls2B_loop.log
