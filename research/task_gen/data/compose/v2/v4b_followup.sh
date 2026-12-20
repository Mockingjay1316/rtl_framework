#!/bin/bash
# CPUs 4-7 after v4b: R7 for v4b's hold-only near miss, then chunk v4c (moved here from 16-19, which stays with
# the local stage-A flows until they finish)
C=/tmp/claude-1000/s/593711279443/scratchpad/compose; cd $C
MEM=8g ./local_rx.sh R7 cx_v4b 4-7 cx_factory_test_cejmu < /dev/null
MEM=8g ./local_compose.sh pairs_v4c.tsv cx_v4c 4-7 4-7
