#!/bin/bash
# Classification round 6, stage A, second try at the cls6c half (cls6A.sh's first try stopped copying sources on a
# dangling editor lock link, src/.#project.v in ttsky25a's brent_kung; the link was removed).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6c --slots "12-15 16-19" --recipes def \
  --control-recipes "" --also "" > $S/cls6c.log 2>&1; echo CLS6C_DONE >> $S/cls6c.log
