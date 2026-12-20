#!/bin/bash
# Round 3, stage B loop, restarted to read the local rerun of amd64's unreported stage-A designs (cls3l2) as well;
# runs on CPUs 8-11 and 12-15 until cls3l2 is done and nothing new comes in. (cls3r is still collected if the host
# returns.)
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while :; do
  timeout 60 scp -q -o ConnectTimeout=10 mockingjay@10.0.0.156:rtlbench/cls3r/flows.jsonl $S/cls3r/flows.jsonl.new < /dev/null 2>/dev/null \
    && mv $S/cls3r/flows.jsonl.new $S/cls3r/flows.jsonl
  [ -f $S/cls3l2/flows/results.tsv ] && python3 -c "
import sys; sys.path.insert(0, 'research/task_gen/pipeline')
import pipe_search as p; p.collect('$S/cls3l2')" > /dev/null 2>&1
  line=$(python3 research/task_gen/classify/round2.py stageb $S/cls3B $S/cls3l $S/cls3r $S/cls3l2 2>&1); echo "$(date +%T) $line" >> $S/cls3B_loop.log
  added=$(echo "$line" | sed -n 's/.*, \([0-9]*\) designs added.*/\1/p')
  TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls3B --slots "8-11 12-15" \
    --recipes R1,R4,D4R4 --control-recipes "" --also "" >> $S/cls3B_loop.log 2>&1
  grep -q CLS3L2_DONE $S/cls3l2.log 2>/dev/null && [ "${added:-1}" = 0 ] && break
  sleep 300
done
echo CLS3B_DONE >> $S/cls3B_loop.log
