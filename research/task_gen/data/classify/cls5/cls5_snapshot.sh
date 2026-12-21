#!/bin/bash
# copy round 5's flow records and plans into research/task_gen/data/classify/cls5 (run before each commit)
S=/tmp/claude-1000/s/593711279443/scratchpad
D=/home/mockingjay/research/rtl_framework/research/task_gen/data/classify/cls5
cd /home/mockingjay/research/rtl_framework
for w in $S/cls5l* $S/cls5m* $S/cls5B* $S/cls5C*; do
  [ -f $w/flows/results.tsv ] && python3 -c "
import sys; sys.path.insert(0, 'research/task_gen/pipeline'); import pipe_search; pipe_search.collect('$w')" > /dev/null 2>&1
done
cat $(ls -d $S/cls5l $S/cls5l[0-9] $S/cls5m $S/cls5m[0-9] 2>/dev/null | sed 's|$|/flows.jsonl|') 2>/dev/null > $D/stageA_flows.jsonl
for w in $(ls -d $S/cls5l[0-9] $S/cls5m[0-9] 2>/dev/null); do b=${w##*/cls5}; cp $w/plan.json $D/stageA_plan_$b.json; done
for w in $(ls -d $S/cls5B* $S/cls5C* 2>/dev/null); do
  [ -f $w/plan.json ] || continue
  b=${w##*/cls5}
  cp $w/plan.json $D/stage${b}_plan.json
  [ -f $w/flows.jsonl ] && cp $w/flows.jsonl $D/stage${b}_flows.jsonl
done
wc -l $D/*_flows.jsonl | sed "s|$D/||"
