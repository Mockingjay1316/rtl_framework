#!/bin/bash
# remote: composite chunks v9b then v9c (tenth round) on CPUs 4-7, flows capped at 8 GB
cd ~/rtlbench
MEM=8g ./remote_compose.sh pairs_v9b.tsv cx_v9b 4-7 4-7
MEM=8g ./remote_compose.sh pairs_v9c.tsv cx_v9c 4-7 4-7
