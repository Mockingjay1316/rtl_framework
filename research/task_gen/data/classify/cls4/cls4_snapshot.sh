#!/bin/bash
# copy round 4's flow records and plans into research/task_gen/data/classify/cls4 (run before each commit)
S=/tmp/claude-1000/s/593711279443/scratchpad
D=/home/mockingjay/research/rtl_framework/research/task_gen/data/classify/cls4
cd /home/mockingjay/research/rtl_framework
for w in $S/cls4l $S/cls4l2 $S/cls4m $S/cls4B* $S/cls4C*; do
  [ -f $w/flows/results.tsv ] && python3 -c "
import sys; sys.path.insert(0, 'research/task_gen/pipeline'); import pipe_search; pipe_search.collect('$w')" > /dev/null 2>&1
done
cat $S/cls4l/flows.jsonl $S/cls4l2/flows.jsonl $S/cls4m/flows.jsonl $S/cls4m2/flows.jsonl 2>/dev/null > $D/stageA_flows.jsonl
[ -f $S/cls4l2/plan.json ] && cp $S/cls4l2/plan.json $D/stageA_plan_l2.json
[ -f $S/cls4m2/plan.json ] && cp $S/cls4m2/plan.json $D/stageA_plan_m2.json
for w in $S/cls4B* $S/cls4C*; do
  [ -d $w ] && [ -f $w/plan.json ] || continue
  b=${w##*/cls4}
  cp $w/plan.json $D/stage${b}_plan.json
  [ -f $w/flows.jsonl ] && cp $w/flows.jsonl $D/stage${b}_flows.jsonl
done
wc -l $D/*_flows.jsonl | sed "s|$D/||"
