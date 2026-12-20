#!/bin/bash
# remote: composite chunk v8c (ninth round, pairs 37-53) on CPUs 4-7 after classification round 2's remote flows
# (remote_cls2r.sh, PID 274482), flows capped at 8 GB
cd ~/rtlbench
while kill -0 274482 2>/dev/null; do sleep 60; done
MEM=8g ./remote_compose.sh pairs_v8c.tsv cx_v8c 4-7 4-7
