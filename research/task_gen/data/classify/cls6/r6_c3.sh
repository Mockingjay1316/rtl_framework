#!/bin/bash
# Round 6: once stage A's large half cls6g is done (CPUs 4-7 and 8-11 free), move half of stage C's unstarted designs to
# the twin cls6C3 on those CPUs (overflow60.sh: 60-minute cap).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while ! grep -q CLS6G_DONE $S/cls6g.log 2>/dev/null; do sleep 60; done
$S/overflow60.sh cls6C cls6C3 half "4-7 8-11" R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2
