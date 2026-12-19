#!/bin/bash
# clos3: DELAY-synthesis + repair recipes for the four tightened-clock candidates that came closest in clos2
cd /home/mockingjay/research/rtl_framework
while pgrep -f 'pipe_search.py flows /tmp/claude-1000/s/593711279443/scratchpad/clos2' > /dev/null; do sleep 20; done
python3 research/task_gen/pipeline/pipe_search.py report /tmp/claude-1000/s/593711279443/scratchpad/clos2 > /tmp/claude-1000/s/593711279443/scratchpad/clos2/report.md 2>&1
MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows /tmp/claude-1000/s/593711279443/scratchpad/clos3 --slots "8-11 12-15" --recipes D4R1,D4R4,D4R7,D0R1,D0R4 --control-recipes "" --also "" > /tmp/claude-1000/s/593711279443/scratchpad/clos3/flows.log 2>&1
python3 research/task_gen/pipeline/pipe_search.py report /tmp/claude-1000/s/593711279443/scratchpad/clos3 > /tmp/claude-1000/s/593711279443/scratchpad/clos3/report.md 2>&1
