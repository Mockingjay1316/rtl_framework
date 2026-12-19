#!/bin/bash
# round 6: slightly looser clocks for vga_ascii and strasti (with R7 their retimed RTL clears slew but misses
# setup by 0.02 to 0.3 ns at 9 / 5.5 ns), bounds first, then flows at the re-picked clock
set -u
cd /home/mockingjay/research/rtl_framework
S=/tmp/claude-1000/s/593711279443/scratchpad/pipe3
PS=research/task_gen/pipeline/pipe_search.py
echo '{"vga_ascii": [9.5, 10], "strasti": [6, 6.5]}' > $S/period_map_r6.json
python3 $PS bound $S --period-map $S/period_map_r6.json --only vga_ascii,strasti --variants orig,ret2,naive2,ret3,iret3 --strategies bD0,bD4 --slots "12 13 14 15" > $S/bound6.log 2>&1
python3 $PS pick $S --margin 0.75 > $S/pick6.txt 2>&1
cp $S/plan.json $S/plan_pick6_all.json
python3 $PS equiv $S --plan plan_pick6_all.json --variants ret3,iret3 --slots "12 13 14 15" > /dev/null 2>&1
python3 $PS flows $S --only vga_ascii,strasti --slots "12-15 8-11" --recipes R7,R1 --control-recipes R7,R1 --also ret2,ret3,iret3 > $S/flows6.log 2>&1
python3 $PS report $S > $S/report.md 2>&1
echo ROUND6_DONE >> $S/flows6.log
