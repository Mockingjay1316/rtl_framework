#!/bin/bash
# Round 6: cls6B2 ran on CPUs 16-19 plus one floating slot; with the load past 60, its unstarted jobs were taken out of its
# queue (kept in cls6B2_queue_held.txt). Once its two workers have finished, rerun cls6B2 on CPUs 16-19 only:
# pipe_search rebuilds the queue from the plan and skips jobs that have results.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while ps -eo args | grep -q "^python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B2 "; do sleep 60; done
mv $S/cls6B2.log $S/cls6B2_run1.log
TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B2 --slots "16-19" \
  --recipes R1,R4,D4R4 --control-recipes "" --also "" > $S/cls6B2.log 2>&1
echo cls6B2_DONE >> $S/cls6B2.log
