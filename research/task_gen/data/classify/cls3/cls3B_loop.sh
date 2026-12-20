#!/bin/bash
# Classification round 3, stage B (R1, R4, D4R4 on designs whose default flow completed but failed signoff), on
# CPUs 8-11 and 12-15, in a loop that follows stage A (cls3l locally, cls3r on amd64) until both are done.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while :; do
  timeout 120 ssh -o BatchMode=yes mockingjay@10.0.0.156 'cd ~/rtlbench/rtl_framework && [ -f ~/rtlbench/cls3r/flows/results.tsv ] && python3 -c "
import sys; sys.path.insert(0, \"research/task_gen/pipeline\")
import pipe_search as p; p.collect(\"/home/mockingjay/rtlbench/cls3r\")"' < /dev/null > /dev/null 2>&1
  timeout 120 scp -q mockingjay@10.0.0.156:rtlbench/cls3r/flows.jsonl $S/cls3r/flows.jsonl < /dev/null 2>/dev/null
  line=$(python3 research/task_gen/classify/round2.py stageb $S/cls3B $S/cls3l $S/cls3r 2>&1); echo "$(date +%T) $line" >> $S/cls3B_loop.log
  added=$(echo "$line" | sed -n 's/.*, \([0-9]*\) designs added.*/\1/p')
  a_done=$(( $(cat $S/cls3l/flows.jsonl 2>/dev/null | wc -l) + $(cat $S/cls3r/flows.jsonl 2>/dev/null | wc -l) ))
  [ -f $S/cls3B/plan.json ] && TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls3B --slots "8-11 12-15" \
    --recipes R1,R4,D4R4 --control-recipes "" --also "" >> $S/cls3B_loop.log 2>&1
  [ "$a_done" -ge 237 ] && [ "${added:-1}" = 0 ] && break
  sleep 300
done
echo CLS3B_DONE >> $S/cls3B_loop.log
