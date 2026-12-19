#!/bin/bash
# round 3 of the sequential pipelining search: a looser clock for sumedh350_dot4 (its retimed RTL only had slew
# violations at 9 ns), and the two designs picked once ret3 / iret3 were bounded
set -u
cd /home/mockingjay/research/rtl_framework
S=/tmp/claude-1000/s/593711279443/scratchpad/pipe3
PS=research/task_gen/pipeline/pipe_search.py
echo '{"sumedh350_dot4": [10, 10.5]}' > $S/period_map_r3.json
python3 $PS bound $S --period-map $S/period_map_r3.json --only sumedh350_dot4 --variants orig,ret2,naive2,ret3,iret3 --strategies bD0,bD4 --slots "4 5 6 7" > $S/bound3.log 2>&1
python3 $PS equiv $S --plan plan_r3.json --variants ret3,iret3 --slots "4 5 6 7" > $S/equiv3.log 2>&1
python3 $PS pick $S --margin 0.75 > $S/pick3.txt 2>&1
cp $S/plan.json $S/plan_pick3_all.json
python3 $PS flows $S --only malex1269_rana_dorada,peterm_weebiano,sumedh350_dot4 --slots "12-15 16-19" --recipes def,R1,R4 --control-recipes R1,R4 --also ret2,ret3,iret3 > $S/flows3.log 2>&1
python3 $PS report $S > $S/report.md 2>&1
echo ROUND3_DONE >> $S/flows3.log
