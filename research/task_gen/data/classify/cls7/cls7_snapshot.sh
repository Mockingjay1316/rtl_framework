#!/bin/bash
# copy round 7's flow records and plans into research/task_gen/data/classify/cls7 (run before each commit)
S=/tmp/claude-1000/s/593711279443/scratchpad
D=/home/mockingjay/research/rtl_framework/research/task_gen/data/classify/cls7
cd /home/mockingjay/research/rtl_framework
for w in cls7a cls7B cls7C; do
  [ -f $S/$w/plan.json ] || continue
  [ -f $S/$w/flows/results.tsv ] && python3 -c "
import sys; sys.path.insert(0, 'research/task_gen/pipeline'); import pipe_search; pipe_search.collect('$S/$w')" > /dev/null 2>&1
  n=$( [ $w = cls7a ] && echo stageA || echo stage${w#cls7} )
  cp $S/$w/plan.json $D/${n}_plan.json
  [ -f $S/$w/flows.jsonl ] && cp $S/$w/flows.jsonl $D/${n}_flows.jsonl
done
wc -l $D/*_flows.jsonl 2>/dev/null | sed "s|$D/||"
