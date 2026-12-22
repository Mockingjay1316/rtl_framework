#!/bin/bash
# run comp3_one.sh over comp3_cands0.txt, 8 at a time; results in comp3_checks.jsonl, COMP3_DONE at the end
S=/tmp/claude-1000/s/593711279443/scratchpad
: > $S/comp3_checks.jsonl
xargs -P 8 -n 1 $S/comp3_one.sh < $S/comp3_cands0.txt >> $S/comp3_checks.jsonl
echo COMP3_DONE >> $S/comp3_all.log
