#!/bin/bash
# remote: composite chunk v6a (seventh round, pairs 1-18) on CPUs 0-3, flows capped at 8 GB
cd ~/rtlbench
MEM=8g ./remote_compose.sh pairs_v6a.tsv cx_v6a 0-3 0-3
