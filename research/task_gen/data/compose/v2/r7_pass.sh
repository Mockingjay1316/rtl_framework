#!/bin/bash
# R7 pass over every chunk with hold/slew near misses (r7_cands.py), on 0-3 once v3a's pipeline is done
C=/tmp/claude-1000/s/593711279443/scratchpad/compose; cd $C
while ! grep -q PIPELINE_DONE cx_v3a/stage2.log 2>/dev/null; do sleep 60; done
python3 r7_cands.py cx_v1c cx_v2b remote_v2c cx_v3a cx_v3b cx_v3c > r7_pass_cands.txt
while read -r dir names; do
  MEM=8g ./local_rx.sh R7 "$dir" 0-3 $names < /dev/null
done < r7_pass_cands.txt
echo R7_PASS_DONE >> r7_pass_cands.txt
