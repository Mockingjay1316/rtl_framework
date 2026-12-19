#!/bin/bash
# remote: wait for chunk B's R5 pass to end, then run composite chunk v2c on CPUs 4-7 (flows capped at 8 GB)
cd ~/rtlbench
while ! grep -q R5_DONE cx_v1b/stage2_r5.log 2>/dev/null; do sleep 60; done
MEM=8g ./remote_compose.sh pairs_v2c.tsv cx_v2c 4-7 4-7
