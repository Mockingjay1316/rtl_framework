#!/bin/bash
# Round 3, stage A: the 35 designs (skip.txt excluded) that the amd64 host (cls3r) had not reported when it went
# offline, run locally on CPUs 16-19 (some had finished there but could not be collected).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls3l2 --slots "16-19" --recipes def --control-recipes "" --also ""
echo CLS3L2_DONE
