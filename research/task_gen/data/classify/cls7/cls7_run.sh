#!/bin/bash
# Classification round 7: the 12 designs whose RTL differs from every earlier-prepared design of their repo. Stages A
# (default flow), B (R1, R4, D4R4 where the default finishes but fails signoff) and C (the other recipes and the density
# perturbations where a stage-B recipe passes) in turn, on CPUs 4-7 and 8-11 with a 60-minute cap, once round 6's
# stage-C twin cls6C4 is done there.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while ps -eo args | grep -q "^python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6C4 "; do sleep 60; done
run() { TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/$1 --slots "4-7 8-11" --recipes $2 \
  --control-recipes "" --also "" > $S/$1.log 2>&1; }
run cls7a def
python3 research/task_gen/classify/round2.py stageb $S/cls7B $S/cls7a >> $S/cls7_run.log 2>&1
[ -f $S/cls7B/plan.json ] && run cls7B R1,R4,D4R4
python3 research/task_gen/classify/round2.py stagec $S/cls7C $S/cls7B >> $S/cls7_run.log 2>&1
[ -f $S/cls7C/plan.json ] && run cls7C R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2
echo CLS7_DONE >> $S/cls7_run.log
