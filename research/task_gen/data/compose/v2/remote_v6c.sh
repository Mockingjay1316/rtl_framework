#!/bin/bash
# remote: composite chunk v6c (seventh round, pairs 37-53) on CPUs 0-3 after v6a, flows capped at 8 GB
cd ~/rtlbench
while ! grep -q PIPELINE_DONE cx_v6a/stage2.log 2>/dev/null; do sleep 60; done
MEM=8g ./remote_compose.sh pairs_v6c.tsv cx_v6c 0-3 0-3
