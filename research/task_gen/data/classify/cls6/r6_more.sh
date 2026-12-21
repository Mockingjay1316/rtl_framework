#!/bin/bash
# Round 6: once the 15-minute load average is below 32, move half of stage C's unstarted designs to the twin cls6C2 on
# one floating slot (overflow60.sh: 60-minute cap); 20 minutes later, once the load is below 32 again, rerun cls6B3
# (its held jobs) on one floating slot. Stage C first: it has 40 designs on one slot, and stage B only adds to them.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
low() { while [ "$(awk '{print ($3 < 32)}' /proc/loadavg)" != 1 ]; do sleep 120; done; }
low
( $S/overflow60.sh cls6C cls6C2 half "0-19" R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2 > $S/cls6C2.log 2>&1 ) &
sleep 1200
low
while ps -eo args | grep -q "^python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B3 "; do sleep 60; done
mv $S/cls6B3.log $S/cls6B3_run1.log
TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B3 --slots "0-19" \
  --recipes R1,R4,D4R4 --control-recipes "" --also "" > $S/cls6B3.log 2>&1
echo cls6B3_DONE >> $S/cls6B3.log
wait
